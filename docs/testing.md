# Test checklist

No automated tests exist. Behaviour depends on real audio hardware, so run this
list before a release and record the result. The GitHub workflow only checks
that the project compiles.

Start at a low level.

- [ ] `bash build.sh` finishes and the icon appears
- [ ] Audio permission prompt appears, and sound plays after allowing it
- [ ] Slider changes loudness while the monitor stays at 100%
- [ ] 0% and Mute are silent
- [ ] Switching to MacBook speakers turns the app off
- [ ] Switching back to the monitor turns it on at the saved level
- [ ] Unplugging and reconnecting the monitor recovers
- [ ] Sleep and wake recovers without a loud burst
- [ ] Control shortcuts work, repeat when held, and are released when inactive
- [ ] The level bar appears and disappears
- [ ] No crackling at the 256-frame buffer; video stays in sync
- [ ] Volume and mute keys work after granting Accessibility
- [ ] Open at Login works after logging out and in
- [ ] Quit restores normal sound

## Results

| Date | Version | Mac | macOS | Monitor and connection | Result |
|---|---|---|---|---|---|
| | | | | | Not yet tested |

## Adding real screenshots

Press Shift-Command-4, capture the open menu, save the files as
`docs/images/menu-active.png` and `menu-inactive.png`, update the image links in
`README.md` and `docs/usage.md`, and remove the "Illustration" captions.
