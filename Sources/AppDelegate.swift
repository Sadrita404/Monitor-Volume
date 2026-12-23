import AppKit
import CoreAudio
import ServiceManagement

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let engine = VolumeEngine()
    private let hotKeys = HotKeys()
    private let hud = LevelHUD()
    private var repeatTimer: Timer?
    private var statusItem: NSStatusItem!
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let slider = NSSlider(value: 30, minValue: 0, maxValue: 100, target: nil, action: nil)
    private let percentLabel = NSTextField(labelWithString: "")
    private var muteItem: NSMenuItem!
    private var keysItem: NSMenuItem!
    private var loginItem: NSMenuItem!
    private var eventTap: CFMachPort?
    private var keyTimer: Timer?
    private var muted = false
    private var volume: Double = 30
    private var pendingRefresh: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if UserDefaults.standard.object(forKey: "volume") != nil {
            volume = UserDefaults.standard.double(forKey: "volume")
        }
        buildMenu()
        hotKeys.onPress = { [weak self] shortcut in self?.pressed(shortcut) }
        hotKeys.onRelease = { [weak self] in self?.stopRepeat() }

        var addr = address(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectAddPropertyListenerBlock(systemObject, &addr, .main) { [weak self] _, _ in
            self?.scheduleRefresh()
        }
        let center = NSWorkspace.shared.notificationCenter
        // The engine is deliberately left running through sleep: stopping it would
        // unmute the original audio and let it play at full volume on wake.
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.restartAudio() }
        }

        refresh()
        setUpVolumeKeys(prompt: true)
    }

    func applicationWillTerminate(_ notification: Notification) { engine.stop() }

    private func buildMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.imagePosition = .imageLeading

        let menu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)

        let view = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 34))
        slider.frame = NSRect(x: 14, y: 6, width: 190, height: 22)
        slider.target = self
        slider.action = #selector(sliderMoved)
        slider.isContinuous = true
        percentLabel.frame = NSRect(x: 210, y: 8, width: 44, height: 18)
        percentLabel.alignment = .right
        view.addSubview(slider)
        view.addSubview(percentLabel)
        let sliderItem = NSMenuItem()
        sliderItem.view = view
        menu.addItem(sliderItem)
        let hint = NSMenuItem(title: "⌃+ louder   ⌃− quieter   ⌃0 mute", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)

        muteItem = menu.addItem(withTitle: "Mute", action: #selector(toggleMute), keyEquivalent: "")
        menu.addItem(.separator())
        keysItem = menu.addItem(withTitle: "Enable keyboard volume keys…", action: #selector(askForKeys), keyEquivalent: "")
        loginItem = menu.addItem(withTitle: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        menu.addItem(withTitle: "Restart audio", action: #selector(restartAudio), keyEquivalent: "")
        menu.addItem(withTitle: "Quit (monitor goes back to full volume)", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items where item.action != nil { item.target = self }
        statusItem.menu = menu
    }

    private func scheduleRefresh(after delay: Double = 0.15) {
        pendingRefresh?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.refresh() }
        pendingRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func refresh() {
        let output = defaultOutputDevice()
        let name = readString(output, kAudioObjectPropertyName)
        var error: String?

        if needsSoftwareVolume(output) {
            if !(engine.isRunning && engine.device == output) {
                applyGain()
                error = engine.start(on: output)
            }
        } else {
            engine.stop()
        }

        if let error = error {
            statusLine.title = error
        } else if engine.isRunning {
            statusLine.title = "Controlling: \(name)"
        } else {
            statusLine.title = "Off: \(name) has its own volume"
        }
        hotKeys.setActive(engine.isRunning)
        updateDisplay()
    }

    private func applyGain() {
        // Squared curve so the slider feels even to the ear.
        let level = Float(volume / 100)
        engine.setGain(muted ? 0 : level * level)
    }

    private func updateDisplay() {
        let active = engine.isRunning
        slider.doubleValue = volume
        slider.isEnabled = active
        muteItem.state = muted ? .on : .off
        percentLabel.stringValue = "\(Int(volume.rounded()))%"
        let symbol = !active ? "speaker.slash" : (muted || volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Monitor Volume")
        statusItem.button?.title = active ? (muted ? " Muted" : " \(Int(volume.rounded()))%") : ""
        keysItem.isHidden = eventTap != nil
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func setVolume(_ value: Double) {
        volume = min(100, max(0, value))
        UserDefaults.standard.set(volume, forKey: "volume")
        applyGain()
        updateDisplay()
    }

    private func step(_ amount: Double) {
        muted = false
        setVolume(volume + amount)
        hud.show(volume: volume, muted: muted)
    }

    private func pressed(_ shortcut: Shortcut) {
        stopRepeat()
        if shortcut == .mute {
            toggleMute()
            hud.show(volume: volume, muted: muted)
            return
        }
        let amount: Double = shortcut == .up ? 5 : -5
        step(amount)
        // Holding the keys keeps changing the volume.
        repeatTimer = Timer(fire: Date().addingTimeInterval(0.3), interval: 0.06, repeats: true) { [weak self] _ in
            self?.step(amount)
        }
        RunLoop.main.add(repeatTimer!, forMode: .common)
    }

    private func stopRepeat() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    @objc private func sliderMoved() {
        muted = false
        setVolume(slider.doubleValue)
    }

    @objc private func toggleMute() {
        muted.toggle()
        applyGain()
        updateDisplay()
    }

    @objc private func restartAudio() {
        engine.stop()
        refresh()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            statusLine.title = "Login item failed: \(error.localizedDescription)"
        }
        updateDisplay()
    }

    @objc private func quit() { NSApp.terminate(nil) }

    // MARK: Keyboard volume keys (needs Accessibility permission)

    @objc private func askForKeys() { setUpVolumeKeys(prompt: true) }

    private func setUpVolumeKeys(prompt: Bool) {
        if eventTap != nil { return }
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        guard AXIsProcessTrustedWithOptions(options) else {
            if keyTimer == nil {
                keyTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                    self?.setUpVolumeKeys(prompt: false)
                }
            }
            return
        }

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            let app = Unmanaged<AppDelegate>.fromOpaque(refcon!).takeUnretainedValue()
            return app.handle(type: type, event: event) ? nil : Unmanaged.passUnretained(event)
        }
        let systemDefined: CGEventMask = 1 << 14
        eventTap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                     options: .defaultTap, eventsOfInterest: systemDefined,
                                     callback: callback,
                                     userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let tap = eventTap else { return }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        keyTimer?.invalidate()
        keyTimer = nil
        updateDisplay()
    }

    /// Returns true if the key press was used here.
    private func handle(type: CGEventType, event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        guard engine.isRunning,
              let nsEvent = NSEvent(cgEvent: event),
              nsEvent.subtype.rawValue == 8 else { return false }

        let key = (nsEvent.data1 & 0xFFFF0000) >> 16
        let isDown = ((nsEvent.data1 & 0xFF00) >> 8) == 0x0A
        switch key {
        case 0:  // volume up
            if isDown { step(5) }
        case 1:  // volume down
            if isDown { step(-5) }
        case 7:  // mute
            if isDown { toggleMute(); hud.show(volume: volume, muted: muted) }
        default:
            return false
        }
        return true
    }
}
