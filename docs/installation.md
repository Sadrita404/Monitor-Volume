# Installation

## 1. Get the developer tools

```sh
xcode-select --install
```

Skip this if they are already installed. The full Xcode app is not required.

## 2. Build and install

From the repository folder:

```sh
bash build.sh
```

This compiles `Sources/*.swift`, assembles `build/Monitor Volume.app`, signs it
ad hoc (no Apple developer account), copies it to `/Applications` and opens it.
An existing copy there is replaced.

To build without installing: `bash build.sh --no-install`.

## 3. Grant permissions

| Permission | Needed for | Required |
|---|---|---|
| System audio recording | Receiving the audio so it can be turned down | Yes |
| Accessibility | The Mac's volume and mute keys | No |

macOS asks for audio permission the first time the app starts capturing. If you
dismissed it, look in **System Settings > Privacy & Security > Screen & System
Audio Recording** and allow Monitor Volume, then choose **Restart audio** in the
app menu. If it still has no sound, quit and reopen the app.

The Control shortcuts need no permission.

Because the build is signed ad hoc, macOS treats a rebuilt copy as a new app.
`build.sh` therefore resets this app's Accessibility entry
(`tccutil reset Accessibility local.monitorvolume`) when it installs, so you
will be asked to allow it again.

## Uninstall

1. Turn off **Open at Login** in the app menu.
2. Choose **Quit**.
3. Delete `/Applications/Monitor Volume.app`.
4. Optionally remove the saved level: `defaults delete local.monitorvolume`
5. Remove it from the two permission lists in System Settings.
