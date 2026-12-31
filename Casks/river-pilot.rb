cask "river-pilot" do
  # River Pilot updates itself, so this always installs the newest release and
  # `brew upgrade` leaves the app alone.
  version :latest
  sha256 :no_check

  url "https://github.com/riverai-org/river-pilot/releases/latest/download/River-Pilot.dmg"
  name "River Pilot"
  desc "Run teams of coding agents"
  homepage "https://river.ai/pilot"

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "River Pilot.app"
  command_wrapper "river-pilot", content: <<~SH
    #!/bin/sh
    set -eu
    app="#{appdir}/River Pilot.app/Contents/MacOS/river-pilot"
    case "${1:-}" in daemon | move) exec "$app" "$@" ;; esac
    project=$(cd "${1:-.}" && pwd)
    RIVER_PILOT_CLI=1 nohup "$app" "$project" >/dev/null 2>&1 &
  SH

  # The installer agent puts a missing app back every hour, and an open window
  # can schedule it again until it quits, so the program it runs goes too.
  uninstall launchctl: [
              "ai.river.pilot.daemon",
              "ai.river.pilot.installer",
            ],
            quit:      "ai.river.pilot",
            signal:    [["TERM", "ai.river.pilot"]],
            trash:     "~/.local/bin/river-pilot-installer-ai.river.pilot"
end
