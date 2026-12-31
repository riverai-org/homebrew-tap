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
  # A renamed copy has the same bundle ID, so processes are matched by file.
  uninstall script: {
    executable: "/bin/sh",
    args:       ["-c", <<~SH, "sh", "#{appdir}/River Pilot.app"],
      programs=$1/Contents/MacOS
      helper=$HOME/.local/bin/river-pilot-installer-ai.river.pilot
      agents=$HOME/Library/LaunchAgents/ai.river.pilot
      domain=gui/$(id -u)
      fail() { echo "$1 River Pilot was not removed." >&2; exit 1; }
      find_running() {
        list=$(ps -xww -o pid=,comm=) || fail "Can't list processes."
        pids=$(
          echo "$list" | while read -r pid program; do
            case "$program" in ("$programs"/* | "$helper") echo "$pid" ;; esac
          done
          # Started by a relative path, or the loop that restarts the background service.
          /usr/sbin/lsof -t -a -d txt "$programs/river-pilot" "$programs/river-pilot-installer" "$helper" 2>/dev/null
          pgrep -f "river-pilot-daemon-loop .*$programs/"
        )
      }
      stopped_within() {
        for _ in $(seq "$1"); do
          find_running
          [ -n "$pids" ] || return 0
          sleep 1
        done
        return 1
      }
      remove_job() {
        launchctl bootout "$domain/ai.river.pilot.$1" 2>/dev/null
        for _ in $(seq 25); do
          launchctl print "$domain/ai.river.pilot.$1" >/dev/null 2>&1 || return 0
          sleep 1
        done
        fail "A background job is still running."
      }
      echo "Stopping River Pilot"
      remove_job daemon
      find_running
      [ -z "$pids" ] || kill $pids 2>/dev/null
      stopped_within 15 || kill -9 $pids 2>/dev/null
      stopped_within 5 || fail "It is still running."
      remove_job installer
      remove_job daemon
      rm -f "$agents.daemon.plist" "$agents.installer.plist" "$helper"
    SH
  }
end
