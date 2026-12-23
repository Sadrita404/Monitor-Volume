# Contributing

Bug reports and pull requests are welcome.

## Reporting a problem

Include your Mac model, macOS version, monitor, connection type (HDMI, USB-C,
adapter), the first line of the app menu, and the steps to reproduce.

## Changing code

1. Fork and create a branch.
2. Build with `bash build.sh --no-install`.
3. Run the relevant items in [docs/testing.md](docs/testing.md).
4. Keep each pull request to one change, and update the docs if behaviour changes.

Keep the audio callback free of allocation, locks and logging. The project has no
third-party dependencies; discuss before adding one.
