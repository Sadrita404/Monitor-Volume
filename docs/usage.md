# Usage

Select the monitor in **System Settings > Sound > Output** (or from Control
Centre). The app detects the change by itself.

![Illustration of the menu when active](images/menu-active.svg)

*Illustration, not a screen capture.*

## Menu

| Item | Effect |
|---|---|
| First line | Which device is being controlled, why the app is off, or an error |
| Slider | Level from 0 to 100% |
| Shortcut reminder | Lists the Control shortcuts |
| Mute | Silences output without losing the level |
| Enable keyboard volume keys… | Asks for Accessibility permission. Hidden once enabled |
| Open at Login | Starts the app when you log in |
| Restart audio | Tears down and rebuilds the audio path |
| Quit | Stops the app. Audio returns to full level |

## When the output is not the monitor

![Illustration of the menu when inactive](images/menu-inactive.svg)

*Illustration, not a screen capture.*

The slider is disabled, and the volume keys behave as macOS normally does.

## Keyboard

These work only while the app is controlling the monitor.

| Keys | Effect | Permission |
|---|---|---|
| Control `=` (or Control Shift `=`, or keypad `+`) | Louder by 5 points | None |
| Control `-` (or keypad `-`) | Quieter by 5 points | None |
| Control `0` | Mute or unmute | None |
| Volume up, down, mute keys | Same actions | Accessibility |

Holding a Control shortcut repeats it. While active, these shortcuts take
priority over the same combinations in other apps. Switch the sound output away
from the monitor to release them.

![Illustration of the on-screen level bar](images/level-indicator.svg)

*Illustration, not a screen capture.*

## The volume curve

The amplitude gain is the slider position squared, which gives finer control at
the quiet end.

| Slider | Gain | Approximate change |
|---|---|---|
| 100% | 1.00 | 0 dB |
| 75% | 0.56 | -5 dB |
| 50% | 0.25 | -12 dB |
| 30% | 0.09 | -21 dB |
| 10% | 0.01 | -40 dB |
| 0% | 0 | silent |
