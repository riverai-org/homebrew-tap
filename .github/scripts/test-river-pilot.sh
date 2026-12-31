#!/bin/bash
# Installs, opens, updates and removes River Pilot with Homebrew on a throwaway
# Mac. It ends River Pilot and removes it, so never run it on your own Mac.
#   test-river-pilot.sh newest|previous   the release to start from
set -euo pipefail

start=$1
app="/Applications/River Pilot.app"
renamed="/Applications/River Pilot Test.app"
helper="$HOME/.local/bin/river-pilot-installer-ai.river.pilot"
data="$HOME/.local/share/river-pilot"
cask=riverai-org/tap/river-pilot
cask_file="$(brew --repository riverai-org/tap)/Casks/river-pilot.rb"
shots="${SHOTS:?}"
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's runners" >&2; exit 1; }
mkdir -p "$shots"

step() { printf '\n=== %s\n' "$*"; }
fail() { shot failed; echo "FAILED: $*" >&2; exit 1; }
shot() { screencapture -x "$shots/$1.png" || true; }
version() { plutil -extract RiverPilotVersion raw -o - "$app/Contents/Info.plist"; }
agents() { launchctl list | grep -F ai.river.pilot || true; }
window() { launchctl list | awk '$3 ~ /^application\.ai\.river\.pilot\./ && $1 != "-" {print $1}'; }
until_true() { # seconds, command...
  local end=$((SECONDS + $1)); shift
  until "$@"; do [ "$SECONDS" -lt "$end" ] || return 1; sleep 2; done
}
closed() { [ -z "$(window)" ]; }
service() { launchctl list | awk '$3 == "ai.river.pilot.daemon" {print $1}'; }
loaded() { launchctl list | grep -qF "$1"; }
cli() { "$app/Contents/MacOS/river-pilot" daemon cli "$@"; }
kept() { cli thread list | tee /dev/stderr | grep -qF "Kept thread"; }

answer() { # macOS asks once whether to open an app from the internet.
  osascript -e 'tell application "System Events" to tell process "CoreServicesUIAgent" to click button "Open" of window 1' || echo "no question to answer"
}
closed_here() { ! pgrep -qf "^$app/Contents/MacOS/river-pilot( /|\$)"; }
relative() { (cd "$app/Contents/MacOS" && exec ./river-pilot); }
uninstall() {
  brew uninstall river-pilot
  sleep 75 # Longer than an open window waits before it schedules the update job.
  agents
  pgrep -fl "$app/" && fail "still running"
  [ -z "$(launchctl list | awk '$3 ~ /^ai\.river\.pilot\./')" ] || fail "a background job is left"
  [ ! -e "$app" ] || fail "the app is left"
  [ ! -e "$helper" ] || fail "the update program is left"
  for plist in ~/Library/LaunchAgents/ai.river.pilot.*; do
    [ ! -e "$plist" ] || fail "$plist is left"
  done
  command -v river-pilot && fail "the command is left"
  true
}

open_app() { # name of the screenshot, command that opens it
  local name=$1; shift
  "$@" &
  sleep 10
  shot "$name-asked"
  answer
  until_true 90 loaded ai.river.pilot.daemon || { agents; fail "the background service did not start"; }
  until_true 120 loaded ai.river.pilot.installer || { agents; fail "the update job was not scheduled"; }
  sleep 5
  shot "$name-open"
  agents
  pgrep -fl 'River Pilot.app' || true
  pgrep -f AppTranslocation && fail "macOS runs the app from a temporary read-only copy, so it can't update"
  true
}

step "Install"
if [ "$start" = previous ]; then
  tag=$(gh api 'repos/riverai-org/river-pilot/releases?per_page=60' \
    --jq '[.[]|select(.prerelease|not)|.tag_name|select(startswith("river-pilot/2"))][1]')
  echo "Starting from $tag"
  sed -i '' "s#releases/latest/download#releases/download/$tag#" "$cask_file"
fi
brew install "$cask"
first=$(version)
echo "Installed $first"
xattr -p com.apple.quarantine "$app"
codesign --verify --deep --strict "$app"
xcrun stapler validate "$app"
spctl --assess --type execute -vv "$app"
command -v river-pilot

step "Open it for the first time"
open_app 1-first open "$app"
cli thread new "Hello" --title "Kept thread" --cwd "$HOME" || true
until_true 30 kept || fail "could not make a thread"

if [ "$start" = previous ]; then
  step "Update itself"
  git -C "$(dirname "$cask_file")" checkout -q -- river-pilot.rb
  kill -TERM "$(window)"
  until_true 30 closed || fail "the window did not close"
  for _ in $(seq 20); do
    "$helper" heal || true # Says so and stops while another update check runs.
    second=$(version)
    [ "$first" = "$second" ] || break
    sleep 5
  done
  echo "$first updated itself to $second"
  [ "$first" != "$second" ] || fail "it did not update"
  open_app 2-updated open "$app"
  pid=$(service)
  brew list --cask | grep -vx river-pilot | xargs brew pin --cask # GitHub's own apps
  brew upgrade --cask
  [ "$(version)" = "$second" ] || fail "brew upgrade changed the app"
  [ "$(service)" = "$pid" ] || fail "brew upgrade restarted the background service"
fi

step "Uninstall while it is open, beside a renamed copy"
cp -R "$app" "$renamed"
open "$renamed" &
sleep 10
answer
until_true 60 pgrep -qf "$renamed" || fail "the renamed copy did not open"
# An open window schedules the update job again now and then. Do it all the time.
while ! closed_here; do "$app/Contents/MacOS/river-pilot-installer" follow on || true; done 2>/dev/null &
(sleep 3; shot 3-uninstalling) &
uninstall
pgrep -fl "$renamed" || fail "uninstalling stopped a renamed copy"
pkill -f "$renamed" || true
ls -la "$data"

step "Install again"
brew install "$cask"
open_app 4-again river-pilot "$HOME"
until_true 30 kept || fail "the thread from before is gone"

step "Reinstall while it is open"
brew reinstall river-pilot
closed_here || fail "reinstalling left the old app open"
open_app 5-reinstalled relative
until_true 30 kept || fail "the thread from before is gone"

step "Refuse to uninstall a copy it can't identify"
pid=$(service)
brew uninstall river-pilot && fail "uninstalled beside an app opened by a relative path"
codesign --verify --deep --strict "$app"
[ "$(service)" = "$pid" ] || fail "the refused uninstall stopped the background service"
[ -e "$helper" ] || fail "the refused uninstall removed the update program"
loaded ai.river.pilot.installer || fail "the refused uninstall removed the update job"
pkill -f '^\./river-pilot'

step "Uninstall with the background service in its own restart loop"
launchctl bootout "gui/$(id -u)/ai.river.pilot.daemon"
"$app/Contents/MacOS/river-pilot" daemon start
pgrep -f "river-pilot-daemon-loop .*$app/" || fail "the restart loop did not start"
cp -R "$app" "$RUNNER_TEMP/River Pilot.app"
uninstall

step "Leave an app installed by hand alone"
mv "$RUNNER_TEMP/River Pilot.app" "$app"
brew install "$cask" && fail "Homebrew took over an app it did not install"
codesign --verify --deep --strict "$app"
echo "All steps passed"
