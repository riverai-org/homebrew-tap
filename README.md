# River Homebrew Tap

Homebrew packages for [River](https://river.ai) software.

## Install River CLI

```sh
brew install riverai-org/tap/river
```

## Install River Pilot

[River Pilot](https://river.ai/pilot) runs on an Apple silicon Mac with macOS 14 or newer.

```sh
brew install riverai-org/tap/river-pilot
```

River Pilot updates itself, so `brew upgrade` leaves it alone. If you already have the app from a download, you don't need Homebrew for updates.

`brew upgrade river-pilot`, `brew upgrade --greedy` and `brew reinstall river-pilot` do replace the app with the latest release and close it first, even if you use the main channel and have a newer build.

To uninstall, run this in Terminal, not from a River Pilot thread. It stops River Pilot and its running agents:

```sh
brew uninstall river-pilot
```

Your threads and settings stay in `~/.local/share/river-pilot`, `~/.config/river-pilot` and `~/Library/Application Support/ai.river.pilot`. Installing again brings them back.

## License

Apache-2.0 — see [LICENSE](LICENSE).
