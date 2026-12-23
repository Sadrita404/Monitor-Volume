import Carbon.HIToolbox
import Foundation

// MARK: - Global shortcuts (no permission needed)

enum Shortcut: UInt32 { case up = 1, down = 2, mute = 3 }

final class HotKeys {
    var onPress: ((Shortcut) -> Void)?
    var onRelease: (() -> Void)?
    private var refs: [EventHotKeyRef] = []
    private var handlerInstalled = false

    private func installHandler() {
        if handlerInstalled { return }
        var types = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
        ]
        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            let keys = Unmanaged<HotKeys>.fromOpaque(userData!).takeUnretainedValue()
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            if GetEventKind(event) == UInt32(kEventHotKeyPressed), let shortcut = Shortcut(rawValue: id.id) {
                keys.onPress?(shortcut)
            } else {
                keys.onRelease?()
            }
            return noErr
        }, 2, &types, Unmanaged.passUnretained(self).toOpaque(), nil)
        handlerInstalled = true
    }

    /// Only active while the monitor is in use, so other apps keep these keys otherwise.
    func setActive(_ active: Bool) {
        if active == !refs.isEmpty { return }
        if !active {
            refs.forEach { UnregisterEventHotKey($0) }
            refs = []
            onRelease?()
            return
        }
        installHandler()
        let control = UInt32(controlKey)
        let controlShift = UInt32(controlKey | shiftKey)
        let list: [(Int, UInt32, Shortcut)] = [
            (kVK_ANSI_Equal, control, .up), (kVK_ANSI_Equal, controlShift, .up), (kVK_ANSI_KeypadPlus, control, .up),
            (kVK_ANSI_Minus, control, .down), (kVK_ANSI_KeypadMinus, control, .down),
            (kVK_ANSI_0, control, .mute)
        ]
        for (code, modifiers, shortcut) in list {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x4D564F4C), id: shortcut.rawValue)
            RegisterEventHotKey(UInt32(code), modifiers, id, GetApplicationEventTarget(), 0, &ref)
            if let ref = ref { refs.append(ref) }
        }
    }
}
