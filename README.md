<p align="center">
  <img src="docs/images/hero.jpg" alt="TimeDog: time tracking in the menu bar" width="880">
</p>

# TimeDog

A small time tracker for the macOS menu bar. Start a timer, and if you remembered it late, move the start back without stopping it.

- **Fix a late start.** Shift the start of the running session in five-minute steps.
- **See your day.** Every session is a colored block on the timeline.
- **Compare projects.** The overview adds up today's time per project.
- **Close it any time.** A running session continues after you quit, restart or crash.
- **Stays on your Mac.** One local JSON file. No account, no network requests.

| Timeline | Overview |
| --- | --- |
| <img src="docs/images/timeline.png" alt="Timeline tab with a running session and four finished ones" width="400"> | <img src="docs/images/overview.png" alt="Overview tab with time per project" width="400"> |

The screenshots show sample data.

## Install

There is no ready-made download yet, so you build TimeDog yourself. It takes about a minute and about 200 MB of disk space. You can delete the hidden `.build` folder afterwards.

You need:

- macOS 14.5 or later to build. The finished app is made for macOS 13 and later.
- Swift 6, from Xcode 16 or later, or from Apple's free Command Line Tools: `xcode-select --install`. Check it with `swift --version`.

```sh
git clone https://github.com/ugenyng/TimeDog.git
cd TimeDog
scripts/build-app.sh
cp -R build/TimeDog.app /Applications/
open /Applications/TimeDog.app
```

No window opens and no icon appears in the Dock. Look for the hourglass at the top right of the screen, in the menu bar. If it is not there, the menu bar may be full: quit another menu bar app to make room. On a MacBook with a notch, macOS hides the icons that do not fit.

**Update.** Quit TimeDog, then run this in the `TimeDog` folder. Your data stays in place.

```sh
git pull
scripts/build-app.sh
rm -rf /Applications/TimeDog.app
cp -R build/TimeDog.app /Applications/
open /Applications/TimeDog.app
```

**Uninstall.** Quit TimeDog and move it from Applications to the Trash. To remove your records too, delete the [data folder](#your-data).

**Start at login.** To start TimeDog when you log in, add it in **System Settings > General > Login Items**.

## Use

1. Click the hourglass in the menu bar.
2. Pick a project, type what you are working on, and press Return.
3. Started late? **−5** moves the start back five minutes, **+5** moves it forward.
4. Press **Stop** when you finish.

The menu bar shows the running time. You can switch the project of a running session from the menu at the top left. To quit, use the power button at the bottom right.

## Your data

Everything is in one file:

```
~/Library/Application Support/TimeDog/data.json
```

Copy it to make a backup. Delete it while TimeDog is closed to start over. If TimeDog cannot read the file, it keeps it as `data-unreadable-….json` in the same folder and starts a new one.

Dates are stored as seconds since January 1, 2001 (UTC).

To try TimeDog with separate data, set another folder:

```sh
TIMEDOG_DATA_DIR=/tmp/timedog build/TimeDog.app/Contents/MacOS/TimeDog
```

## Limitations

- The window shows today only. Older sessions stay in the data file.
- You cannot edit a finished session, only delete it.
- Moving the start back can overlap the previous session. TimeDog then counts both.
- There is no export or sync.
- The app is not notarized by Apple. A copy that you build yourself opens normally, but a copy sent to another Mac shows a security warning.

## Development

| Command | What it does |
| --- | --- |
| `scripts/test.sh` | Runs the unit tests |
| `scripts/build-app.sh` | Builds `build/TimeDog.app` for this Mac |
| `UNIVERSAL=1 scripts/build-app.sh` | Builds for Apple silicon and Intel |
| `scripts/make-icons.sh` | Redraws the icons from the SVG files in `docs/images` |

| Folder | Contents |
| --- | --- |
| `Sources/TimeDogCore` | Data model, storage and time calculations, without UI |
| `Sources/TimeDog` | Menu bar app in SwiftUI and AppKit |
| `Tests` | Tests for the core |
| `Resources` | Icons, `Info.plist`, English and Russian texts |

TimeDog has no third-party dependencies.

## History

TimeDog has been in development since September 2026. The public repository starts from a clean copy made in December 2026, so earlier commits are not here.

## License

[MIT](LICENSE)

Made by [Yevhenii Zubov](https://lucianforseti.vercel.app).
