# Troubleshooting

| Symptom | What to try |
|---|---|
| No sound while the app is running | Allow audio recording permission (see [installation](installation.md)), then quit and reopen |
| Full volume although the menu shows a level | Choose **Restart audio**. Check that the first menu line says "Controlling" |
| Menu says "Off: … has its own volume" | The selected output is not the monitor, or macOS can already control it |
| "Audio system not ready" | Choose **Restart audio** after a few seconds |
| "Could not capture audio" or "Could not create audio device" | Note the number in brackets and open an issue |
| Volume keys do nothing | Grant Accessibility permission; after a rebuild, remove and re-add the app |
| Crackling or dropouts | Open an issue with your Mac model; the requested buffer size is in `VolumeEngine.swift` |
| A Control shortcut stopped working in another app | The app uses it while active; switch output away from the monitor |
| Echo or doubled sound | Quit other audio routing tools and try again |
| Build fails | Run `xcode-select -p` to confirm the tools are installed, then attach the full output to an issue |

Quitting the app always removes its audio path. It returns the sound to the
monitor at full level, so pause playback first.
