<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/cup-on-dark.png">
    <img src="assets/cup-on-light.png" width="96" alt="Coffee icon">
  </picture>
</p>

<h1 align="center">Coffee</h1>

<p align="center">
  A tiny macOS menu bar app that keeps your Mac awake — <b>even with the lid closed</b>.<br>
  One click on, one click off. No windows, no settings, no Dock icon.
</p>

<p align="center">
  <a href="https://github.com/michaljach/coffee/releases/latest"><img src="https://img.shields.io/github/v/release/michaljach/coffee?label=release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-12%2B-black?logo=apple" alt="macOS 12+">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-black" alt="Universal binary">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-black" alt="MIT license"></a>
</p>

---

## Install

```sh
brew trust --cask michaljach/tap/coffee   # Homebrew 7+ requires trusting third-party casks
brew install --cask michaljach/tap/coffee
```

Homebrew asks for your password **once**, during install. After that, toggling never prompts.

## Usage

| Icon | State |
|:---:|---|
| <picture><source media="(prefers-color-scheme: dark)" srcset="assets/cup-off-dark.png"><img src="assets/cup-off-light.png" width="24" alt="Empty cup"></picture> | **Off** — your Mac sleeps normally |
| <picture><source media="(prefers-color-scheme: dark)" srcset="assets/cup-on-dark.png"><img src="assets/cup-on-light.png" width="24" alt="Full cup"></picture> | **On** — sleep is disabled, including when you close the lid |

- **Click** the cup to toggle.
- **Right-click** (or ⌃-click) for the current state, settings, and **Quit**.

### Pause on Battery

Enable **Pause on Battery** in the right-click menu to keep your Mac awake only while it's
plugged in. On battery, Coffee pauses (the cup dims) and your Mac sleeps normally — so a closed
MacBook won't drain in your bag. Plug back in and it resumes automatically.

To start Coffee automatically, add it in **System Settings → General → Login Items**.

## How it works

Most keep-awake tools (including `caffeinate`) hold a power assertion, which macOS ignores when you
close the lid (unless an external display is connected). Coffee instead flips the system-wide
setting directly:

```sh
pmset -a disablesleep 1   # on
pmset -a disablesleep 0   # off
```

That setting needs root, but Coffee itself never uses `sudo`. Instead, the Homebrew install adds a
tiny root LaunchDaemon (`/Library/LaunchDaemons/com.michaljach.coffee.daemon.plist`) and a
one-byte state file, `/Library/Application Support/Coffee/wanted`:

- Coffee writes `1` or `0` to the state file. Only your user can write it, and the folder is owned
  by root, so the file can't be swapped for a symlink.
- launchd notices the change and runs a one-line script, embedded in the root-owned plist, that
  accepts only `0` or `1` and runs `pmset -a disablesleep` with it. Nothing is run from the app
  bundle, and there's no sudoers rule, so tools like Kolide have no passwordless sudo to flag.

If the daemon isn't installed (or you're a different user on the Mac), Coffee falls back to the
standard macOS admin password prompt. macOS may show a "Background Items Added" notification
for the daemon during install. It's listed under Coffee in **System Settings → General → Login Items**.

On launch, Coffee reads the current state from `pmset -g`, so the icon is always accurate.

> [!WARNING]
> Quitting Coffee does **not** turn sleep back on — the setting is system-wide and persists.
> Toggle it off before quitting. A MacBook kept awake with the lid closed in a bag can get hot.

## Uninstall

```sh
brew uninstall --cask coffee
```

This quits the app, re-enables sleep, and removes the daemon and its state file.

## Build from source

Requires the Xcode Command Line Tools. The whole app is a single file, [`main.swift`](main.swift).

```sh
./build.sh                      # build Coffee.app (universal)
./build.sh install              # build, install to /Applications, relaunch
./install-daemon.sh             # optional: prompt-free toggling without Homebrew
./install-daemon.sh uninstall   # remove it, re-enable sleep
./build.sh release              # zip for a GitHub release
```

## License

[MIT](LICENSE) © Michal Jach
