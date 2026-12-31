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

To uninstall:

```sh
brew uninstall river-pilot
```

This stops River Pilot and its running agents first, so run it in Terminal, not from a River Pilot thread. The same goes for `brew reinstall river-pilot`, `brew upgrade river-pilot` and `brew upgrade --greedy`: they put the latest release in place, even over a newer build from the main channel, and you open the app again yourself.

Your threads and settings stay in `~/.local/share/river-pilot`, `~/.config/river-pilot` and `~/Library/Application Support/ai.river.pilot`. Homebrew never removes them, and installing again brings them back.

## License

Apache-2.0 — see [LICENSE](LICENSE).
