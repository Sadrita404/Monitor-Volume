import CoreAudio
import Foundation

// MARK: - Core Audio helpers

func address(_ selector: AudioObjectPropertySelector,
             _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
             _ element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
}

let systemObject = AudioObjectID(kAudioObjectSystemObject)

func readUInt32(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32 {
    var addr = address(selector)
    var value: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    AudioObjectGetPropertyData(object, &addr, 0, nil, &size, &value)
    return value
}

func readString(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String {
    var addr = address(selector)
    var value: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    let status = AudioObjectGetPropertyData(object, &addr, 0, nil, &size, &value)
    guard status == noErr, let string = value?.takeRetainedValue() else { return "" }
    return string as String
}

func defaultOutputDevice() -> AudioObjectID {
    AudioObjectID(readUInt32(systemObject, kAudioHardwarePropertyDefaultOutputDevice))
}

func hasOwnVolumeControl(_ device: AudioObjectID) -> Bool {
    for element: AudioObjectPropertyElement in [0, 1, 2] {
        var addr = address(kAudioDevicePropertyVolumeScalar, kAudioObjectPropertyScopeOutput, element)
        var settable: DarwinBoolean = false
        if AudioObjectHasProperty(device, &addr),
           AudioObjectIsPropertySettable(device, &addr, &settable) == noErr,
           settable.boolValue { return true }
    }
    return false
}

/// True for the Acer KA270, or any HDMI/DisplayPort screen macOS cannot set the volume of.
func needsSoftwareVolume(_ device: AudioObjectID) -> Bool {
    if hasOwnVolumeControl(device) { return false }
    if readString(device, kAudioObjectPropertyName).contains("KA270") { return true }
    let transport = readUInt32(device, kAudioDevicePropertyTransportType)
    return transport == kAudioDeviceTransportTypeHDMI || transport == kAudioDeviceTransportTypeDisplayPort
}

func ownProcessObject() -> AudioObjectID {
    var addr = address(kAudioHardwarePropertyTranslatePIDToProcessObject)
    var pid = getpid()
    var object = AudioObjectID(kAudioObjectUnknown)
    var size = UInt32(MemoryLayout<AudioObjectID>.size)
    AudioObjectGetPropertyData(systemObject, &addr, UInt32(MemoryLayout<pid_t>.size), &pid, &size, &object)
    return object
}
