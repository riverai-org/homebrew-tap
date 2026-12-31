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
    app=#{"#{appdir}/River Pilot.app/Contents/MacOS/river-pilot".shellescape}
    case "${1:-}" in daemon | move) exec "$app" "$@" ;; esac
    project=$(cd "${1:-.}" && pwd)
    RIVER_PILOT_CLI=1 nohup "$app" "$project" >/dev/null 2>&1 &
  SH

  # An hourly job puts a missing app back, and an open window schedules that job
  # again every minute. So everything this copy runs stops before the job goes.
  # A renamed copy has the same bundle ID, so processes are matched by path.
  uninstall script: {
    executable: "/bin/sh",
    args:       ["-c", <<~SH, "sh", "#{appdir}/River Pilot.app"],
      app=$1
      helper=$HOME/.local/bin/river-pilot-installer-ai.river.pilot
      agents=$HOME/Library/LaunchAgents/ai.river.pilot
      domain=gui/$(id -u)
      running() {
        for pid in $(pgrep river-pilot); do
          case "$(ps -ww -o comm= -p "$pid")" in "$app"/* | "$helper") echo "$pid" ;; esac
        done
      }
      stopped_within() {
        for _ in $(seq "$1"); do
          [ -n "$(running)" ] || return 0
          sleep 1
        done
        return 1
      }
      echo "Stopping River Pilot"
      launchctl bootout "$domain/ai.river.pilot.daemon" 2>/dev/null
      kill $(running) 2>/dev/null
      stopped_within 15 || kill -9 $(running) 2>/dev/null
      stopped_within 5 || { echo "River Pilot is still running. Quit it and try again." >&2; exit 1; }
      launchctl bootout "$domain/ai.river.pilot.installer" 2>/dev/null
      rm -f "$agents.daemon.plist" "$agents.installer.plist" "$helper"
    SH
  }
end
