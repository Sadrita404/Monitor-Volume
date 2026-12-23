<img src="docs/images/icon.png" alt="" width="96">

# Monitor Volume

A small macOS menu bar app that gives you a volume control for monitor speakers
that macOS cannot adjust.

It was written for one setup: a MacBook connected to an Acer KA270 (listed in
macOS as **KA270 P6**). With the monitor selected as the sound output, the Mac's
volume control is unavailable, and music plays at whatever the monitor's own menu
is set to. This app leaves the monitor at 100% and turns the audio down on the
Mac before it is sent.

![Illustration of the Monitor Volume menu while controlling the KA270 P6](docs/images/menu-active.svg)

*Illustration drawn from the source code, not a screen capture.*

> **Project status: early and unverified.** Version 1.1 has no recorded
> build or hardware test yet. See the [test checklist](docs/testing.md).

## What it does

- Volume slider and mute in the menu bar, with the level shown next to the icon.
- Turns itself on when the default output is an HDMI or DisplayPort device with
  no volume control of its own, and off otherwise.
- Keyboard shortcuts while active, with no permission needed: Control and `=`
  (louder), Control and `-` (quieter), Control and `0` (mute). Hold to repeat.
- Optionally handles the Mac's own volume and mute keys.
- Shows a small on-screen level bar when you change the volume from the keyboard.
- Remembers the level (30% on first run).
- Optional "Open at Login".

## What it does not do

- It does not change any setting on the monitor, and does not use DDC.
- It does not boost above the source level.
- It does not offer per-app volume or an equaliser.
- It handles the first two output channels only (stereo).

## Requirements

- macOS 14.2 or later (the Core Audio process tap API).
- Apple's command line developer tools, to build it.

## Install

```sh
git clone <your-repository-url> monitor-volume
cd monitor-volume
bash build.sh
```

Full steps and permissions: [docs/installation.md](docs/installation.md).

## Before you rely on it

The monitor stays at 100%, so anything that bypasses the app is loud. That
includes quitting it, a crash, and the short moment after you switch output to
the monitor before the app takes over. Pause playback before quitting.

## How it works

```mermaid
flowchart LR
    A[Apps playing audio] --> B[Core Audio process tap<br/>original is muted]
    B --> C[Private aggregate device]
    C --> D[Multiply by gain]
    D --> E[KA270 P6<br/>fixed at 100%]
    S[Slider and volume keys] --> D
```

Details: [docs/architecture.md](docs/architecture.md).

## Privacy

Audio is processed in memory and written straight back to the output device. The
source contains no networking and no file recording. The only thing saved is the
volume level. macOS still asks for audio capture permission, because capturing is
how the app receives the sound.

## Documentation

- [Installation](docs/installation.md)
- [Usage](docs/usage.md)
- [Architecture](docs/architecture.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Testing](docs/testing.md)
- [References and related projects](docs/references.md)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Reports from other monitors and macOS
versions are especially useful.

## License

[MIT](LICENSE)
