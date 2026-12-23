import CoreAudio
import Foundation

// MARK: - Audio engine

/// Captures all other apps' audio, mutes the original, and plays it back quieter.
final class VolumeEngine {
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let target = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    private let current = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    private(set) var device = AudioObjectID(kAudioObjectUnknown)

    init() {
        target.initialize(to: 0)
        current.initialize(to: 0)
    }

    var isRunning: Bool { procID != nil }

    func setGain(_ gain: Float) { target.pointee = gain }

    /// Returns nil on success, otherwise a short error message.
    func start(on output: AudioObjectID) -> String? {
        stop()
        let me = ownProcessObject()
        // Without excluding ourselves the app would capture its own output.
        guard me != kAudioObjectUnknown else { return "Audio system not ready" }

        let tap = CATapDescription(stereoGlobalTapButExcludeProcesses: [me])
        tap.uuid = UUID()
        tap.name = "Monitor Volume"
        tap.isPrivate = true
        tap.muteBehavior = .mutedWhenTapped

        var status = AudioHardwareCreateProcessTap(tap, &tapID)
        guard status == noErr else { return "Could not capture audio (\(status))" }

        let uid = readString(output, kAudioDevicePropertyDeviceUID)
        let description: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Monitor Volume",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: uid,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: uid]],
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapUIDKey: tap.uuid.uuidString,
                kAudioSubTapDriftCompensationKey: true
            ]]
        ]
        status = AudioHardwareCreateAggregateDevice(description as CFDictionary, &aggregateID)
        guard status == noErr else { stop(); return "Could not create audio device (\(status))" }

        let target = self.target
        let current = self.current
        current.pointee = 0   // fade in from silence

        status = AudioDeviceCreateIOProcIDWithBlock(&procID, aggregateID, nil) { _, inData, _, outData, _ in
            let inputs = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inData))
            let outputs = UnsafeMutableAudioBufferListPointer(outData)
            for buffer in outputs {
                if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
            }
            // The tap is the last input stream.
            guard let source = inputs.last, let sourceData = source.mData,
                  source.mNumberChannels > 0 else { return }
            let src = sourceData.assumingMemoryBound(to: Float.self)
            let srcChannels = Int(source.mNumberChannels)
            let srcFrames = Int(source.mDataByteSize) / (MemoryLayout<Float>.size * srcChannels)

            let from = current.pointee
            let to = target.pointee
            var firstChannel = 0
            for buffer in outputs {
                let channels = Int(buffer.mNumberChannels)
                guard channels > 0, let data = buffer.mData else { continue }
                let dst = data.assumingMemoryBound(to: Float.self)
                let dstFrames = Int(buffer.mDataByteSize) / (MemoryLayout<Float>.size * channels)
                let frames = min(srcFrames, dstFrames)
                for frame in 0..<frames {
                    let gain = from + (to - from) * Float(frame + 1) / Float(frames)
                    for channel in 0..<channels where firstChannel + channel < 2 {
                        let pick = min(firstChannel + channel, srcChannels - 1)
                        dst[frame * channels + channel] = src[frame * srcChannels + pick] * gain
                    }
                }
                firstChannel += channels
            }
            current.pointee = to
        }
        guard status == noErr else { stop(); return "Could not start audio (\(status))" }

        // Smaller buffer: volume changes and video sync react faster.
        var bufferAddress = address(kAudioDevicePropertyBufferFrameSize)
        var frames: UInt32 = 256
        AudioObjectSetPropertyData(aggregateID, &bufferAddress, 0, nil,
                                   UInt32(MemoryLayout<UInt32>.size), &frames)

        status = AudioDeviceStart(aggregateID, procID)
        guard status == noErr else { stop(); return "Could not start audio (\(status))" }

        device = output
        return nil
    }

    func stop() {
        if let proc = procID {
            AudioDeviceStop(aggregateID, proc)
            AudioDeviceDestroyIOProcID(aggregateID, proc)
            procID = nil
        }
        if aggregateID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = AudioObjectID(kAudioObjectUnknown)
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
        device = AudioObjectID(kAudioObjectUnknown)
    }
}
