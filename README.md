# Rest Timer

A small iPhone rest timer for the gym. Tap 1:00, 1:30 or 2:00 between sets. The countdown runs in a Live Activity on the Lock Screen and in the Dynamic Island, with the same three buttons, so you never open the app. When the rest ends, an AlarmKit alarm rings, even with the phone on silent.

<img src="docs/screenshot.png" width="320" alt="Rest Timer main screen">

The Live Activity on the Lock Screen:

<img src="docs/live-activity.png" width="480" alt="Rest Timer Live Activity with 1:00, 1:30 and 2:00 buttons">

## Features

- Three rest buttons. You can change each duration with − and +.
- Live Activity with restart buttons, driven by App Intents.
- AlarmKit alarm at the end of the rest, so it rings on silent. Without alarm permission, it falls back to a notification.
- Swift and SwiftUI, no dependencies. iOS 17 or later (AlarmKit needs iOS 26).

## Run on a Mac

1. Open `apps/restimer/xtool/RestTimer.xcworkspace` in Xcode.
2. Pick the `RestTimer-App` scheme and an iPhone simulator, then Run.

The Xcode project is committed. Xcode reads the code from the Swift package, so you only need to regenerate the project (`apps/restimer/xcode-project.sh`, on Linux) when the targets in `xtool.yml` or `Package.swift` change.

To install it on your own iPhone from Xcode, set your team and change the bundle IDs (`com.tinoq.restimer`) to your own.

## Build on Linux

The app is built on Linux with [xtool](https://github.com/xtool-org/xtool):

```sh
apps/restimer/build.sh [TEAM_ID]
```

It writes an unsigned `build/RestTimer.ipa` that you can install with [SideStore](https://sidestore.io).

- It uses the xtool 2 beta (`xtool2`). xtool 1.x leaves the extension binary empty.
- `SWIFT_BIN` sets the Swift toolchain folder (default `~/.local/opt/swift-6.4.2-RELEASE-ubuntu24.04/usr/bin`).
- On Linux, xtool does not create the App Intents index that the Live Activity buttons need. `tools/appintents/appintents-gen.py` writes it. It comes from [xtool-on-linux](https://github.com/cyberneel/xtool-on-linux) (MIT, see `tools/appintents/LICENSE`).
- `TEAM_ID`: SideStore adds your Team ID to the bundle IDs, and iOS looks up intents by bundle ID. Pass it so the index lists every variant.

## License

MIT. See [LICENSE](LICENSE). `tools/appintents` keeps its own MIT license.
