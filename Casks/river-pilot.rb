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
  # again every minute, so the job goes only after this copy has stopped. A
  # renamed copy has the same bundle ID, so processes are matched by path.
  uninstall script: {
    executable: "/bin/sh",
    args:       ["-c", <<~SH, "sh", "#{appdir}/River Pilot.app"],
      programs=$1/Contents/MacOS
      helper=$HOME/.local/bin/river-pilot-installer-ai.river.pilot
      agents=$HOME/Library/LaunchAgents/ai.river.pilot
      fail() { echo "$1 Nothing was removed." >&2; exit 1; }
      find_running() {
        list=$(ps -xww -o pid=,comm=) || fail "Can't list processes."
        pids=$(echo "$list" | while read -r pid program; do
          case "$program" in ("$programs"/* | "$helper") echo "$pid" ;; esac
        done)
      }
      remove_job() {
        job=gui/$(id -u)/ai.river.pilot.$1
        launchctl bootout "$job" 2>/dev/null
        for _ in $(seq 25); do
          launchctl print "$job" >/dev/null 2>&1
          case $? in
            (112 | 113) return ;; # No such job, or nobody is logged in.
            (0) sleep 1 ;;
            (*) fail "Can't check River Pilot's background jobs." ;;
          esac
        done
        fail "River Pilot's background job didn't stop."
      }
      find_running
      # Started by a relative path, so there is no telling which copy it is.
      echo "$list" | grep -Eq '^ *[0-9]+ +([^/ ].*/)?river-pilot *$' && fail "Quit River Pilot, then run this again."
      echo "Stopping River Pilot"
      remove_job daemon
      if [ -e "$HOME/.local/state/river-pilot/daemon.pid" ]; then # Not run by launchd.
        "$programs/river-pilot" daemon stop >/dev/null || fail "River Pilot's background service didn't stop."
      fi
      for second in $(seq 16); do
        find_running
        [ -n "$pids" ] || break
        case $second in (1 | 9) kill $pids 2>/dev/null ;; esac
        sleep 1
      done
      [ -z "$pids" ] || fail "Quit River Pilot, then run this again."
      remove_job installer
      remove_job daemon
      rm -f "$agents.daemon.plist" "$agents.installer.plist" "$helper"
    SH
  }
end
