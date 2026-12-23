# Architecture

## Source layout

| File | Contents |
|---|---|
| `Sources/main.swift` | Starts the application as a menu bar accessory |
| `Sources/AppDelegate.swift` | Menu, state, device and wake notifications, media keys |
| `Sources/HotKeys.swift` | Control shortcuts through the Carbon hot key API |
| `Sources/LevelHUD.swift` | On-screen level bar |
| `Sources/VolumeEngine.swift` | Process tap, aggregate device and the render callback |
| `Sources/CoreAudioHelpers.swift` | Property reads and the rule for which devices to control |
| `Resources/` | Bundle metadata, usage message and icon |
| `scripts/make_icon.py` | Regenerates the icon (needs Pillow) |

## Device selection

`needsSoftwareVolume` returns false for any device with a settable output volume.
Otherwise it returns true if the name contains `KA270`, or the transport type is
HDMI or DisplayPort.

## Audio path

1. Look up the app's own Core Audio process object.
2. Create a private stereo global tap that excludes that process, with mute
   behaviour `mutedWhenTapped`. Other apps' audio is then silent at the device
   while the tap is being read.
3. Create a private aggregate device containing the monitor and the tap, with
   drift compensation on the tap.
4. Register an IO callback that reads the tap (the last input stream), multiplies
   each sample by the gain, and writes it to the monitor.

Excluding the app's own process matters: without it the app would capture what
it plays.

The gain changes linearly across one buffer to avoid clicks, and starts from
zero, so audio fades in when the engine starts. The callback assumes 32-bit float
samples.

The engine requests a buffer of 256 frames to reduce latency.

## Keyboard input

The Control shortcuts are registered with `RegisterEventHotKey` only while the
engine runs. The Mac's volume keys arrive as system-defined events, read with a
`CGEvent` tap, which requires Accessibility permission.

## Lifecycle

- A change of default output rebuilds or stops the engine after 0.1 s.
- The engine keeps running through sleep, so the original stays muted, and is
  rebuilt 2 s after wake.
- Quitting destroys the aggregate device and the tap.

## Known limitations

- There is a short full-level window when switching to the monitor, and during
  an engine restart.
- The tap is global. If system alerts are sent to a different device, they are
  captured too and replayed on the monitor.
- A change of sample rate or channel layout on the same device is not observed.
  Use **Restart audio**.
- Only the default output device is considered.
