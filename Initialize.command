#!/bin/sh
# Starlight Grid bootstrapper: Initialize (macOS). Double-click to run.
# Every Starlight Grid repository has an Initialize.command (Charter 2.16).
# Prints every step, asks before installing anything, never touches a secret.
# Usage: "Initialize.command" [--check] [--maintainer]
#   --check       only runs the checks, changes nothing
#   --maintainer  passed on to the setup wizard: adds the brand owner's from-scratch steps

CHECK_ONLY=0
WIZARD_ARGS=""
for a in "$@"; do
  case "$a" in
    --check) CHECK_ONLY=1 ;;
    --maintainer) WIZARD_ARGS="--maintainer" ;;
  esac
done

HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/upstream.conf"
WORKSPACE="$(dirname "$HERE")"                 # the StarlightGrid folder (Charter 2.15)
WIZARD_DIR="$WORKSPACE/setup-wizard"

# Logging: a copy of everything printed goes to logs/ in this folder (git-ignored). The newest 20 are kept.
# --check does not write a log. The wizard's own output is not logged here: the log stops at the handoff.
if [ "$CHECK_ONLY" = 0 ] && [ -z "$STARLIGHT_LOGGING" ]; then
  mkdir -p "$HERE/logs" 2>/dev/null
  LOG="$HERE/logs/bootstrap-$(date +%Y%m%d-%H%M%S).log"
  if : >> "$LOG" 2>/dev/null; then
    ls -1t "$HERE"/logs/bootstrap-*.log 2>/dev/null | tail -n +21 | while read -r old; do rm -f "$old"; done
    STATUS_FILE="$(mktemp)"
    {
      exec 3>&1
      { STARLIGHT_LOGGING=1 STARLIGHT_LOG="$LOG" "$0" "$@" 2>&1; echo $? > "$STATUS_FILE"; } | tee -a "$LOG"
    }
    code="$(cat "$STATUS_FILE" 2>/dev/null)"; rm -f "$STATUS_FILE"
    exit "${code:-1}"
  fi
fi

say()  { printf '\n==> %s\n' "$1"; }
ok()   { printf '    ok: %s\n' "$1"; }
note() { printf '    %s\n' "$1"; }
fail() { printf '\n    STOPPED: %s\n\n' "$1"; [ "$CHECK_ONLY" = 0 ] && printf 'Press Return to close this window. ' && { read -r _ < /dev/tty; } 2>/dev/null; exit 1; }
ask()  { printf '    %s [y/N] ' "$1"; { read -r reply < /dev/tty; } 2>/dev/null; [ "$reply" = "y" ] || [ "$reply" = "Y" ]; }

printf 'Starlight Grid bootstrapper\n'
[ "$CHECK_ONLY" = 1 ] && printf '(check mode: nothing will be changed)\n'

say "Checking this is macOS"
[ "$(uname -s)" = "Darwin" ] || fail "Starlight Grid setup supports macOS only (Charter 2.13.3)."
ok "macOS $(sw_vers -productVersion 2>/dev/null)"

say "Checking the workspace folder"
case "$(basename "$WORKSPACE")" in
  StarlightGrid) ok "workspace is $WORKSPACE" ;;
  *) fail "This folder must sit inside a folder named StarlightGrid (found: $(basename "$WORKSPACE")). Clone the repository to <something>/StarlightGrid/bootstrapper." ;;
esac

say "Checking for git and Python 3 (both come with the Apple Command Line Tools)"
have_git=0; have_py=0
if xcode-select -p >/dev/null 2>&1; then
  command -v git >/dev/null 2>&1 && have_git=1
  command -v python3 >/dev/null 2>&1 && have_py=1
fi
[ "$have_git" = 1 ] && ok "git found" || note "git not found"
[ "$have_py" = 1 ] && ok "python3 found" || note "python3 not found"
if [ "$have_git" = 0 ] || [ "$have_py" = 0 ]; then
  [ "$CHECK_ONLY" = 1 ] && fail "Missing tools. Run without --check to install the Apple Command Line Tools."
  note "The Apple Command Line Tools provide both. This opens Apple's own installer."
  ask "Install the Apple Command Line Tools now?" || fail "git and Python 3 are required. Nothing was installed."
  xcode-select --install 2>/dev/null
  fail "Finish Apple's installer, then double-click this file again."
fi

say "Reading the pinned setup-wizard release"
# shellcheck disable=SC1091
. "$HERE/wizard.version"
LOCAL_WIZARD=0
if [ "$TAG" = "UNRELEASED" ]; then
  # Development only: no release is pinned yet. A copy of setup-wizard already in the workspace may be run, with consent.
  if [ -x "$WIZARD_DIR/Initialize.command" ]; then
    note "setup-wizard has no published release yet, but a copy is in your workspace:"
    note "$WIZARD_DIR"
    [ "$CHECK_ONLY" = 1 ] && { note "(check mode: not asking to run it)"; say "Check complete. Nothing was changed."; exit 0; }
    note "This copy is NOT a verified release. Only run it if you put it there or trust it."
    ask "Run this local copy of setup-wizard?" || fail "Nothing was run."
    LOCAL_WIZARD=1
  else
    fail "setup-wizard has no release yet, and there is no local copy to run. (Pinned release file: bootstrapper/wizard.version)"
  fi
else
  ok "release $TAG"
fi

[ "$CHECK_ONLY" = 1 ] && { say "Check complete. Nothing was changed."; exit 0; }

if [ "$LOCAL_WIZARD" = 1 ]; then
  say "Using your local copy of setup-wizard (unverified)"
else
  say "Getting setup-wizard"
  if [ -d "$WIZARD_DIR/.git" ]; then
    note "already cloned at $WIZARD_DIR"
  elif [ -e "$WIZARD_DIR" ]; then
    fail "A setup-wizard folder is already at $WIZARD_DIR, but it is not a downloaded release. Nothing was changed. Move it aside (for example, rename it), then run this again."
  else
    git clone --quiet "$ORG_URL/setup-wizard.git" "$WIZARD_DIR" || fail "Could not clone setup-wizard from $ORG_URL."
  fi
  git -C "$WIZARD_DIR" fetch --quiet --force --tags origin || fail "Could not fetch setup-wizard releases."
  git -C "$WIZARD_DIR" checkout --quiet --detach "$COMMIT" || fail "The pinned commit $COMMIT was not found in setup-wizard. Nothing was started."
  tagged="$(git -C "$WIZARD_DIR" rev-parse --verify --quiet "refs/tags/$TAG^{commit}")"
  [ "$tagged" = "$COMMIT" ] || fail "The setup-wizard release tag $TAG does not match the pinned commit. Nothing was started. (expected $COMMIT, tag points to ${tagged:-nothing})"
  [ -z "$(git -C "$WIZARD_DIR" status --porcelain)" ] || fail "The setup-wizard folder has changes that are not part of the release. Nothing was started. Move the folder aside (for example, rename it) and run this again, so a clean copy can be fetched."
  ok "verified $TAG at $COMMIT"
fi

say "Starting the setup wizard (on this computer only)"
[ -x "$WIZARD_DIR/Initialize.command" ] || fail "setup-wizard has no Initialize.command to start."
[ -n "$STARLIGHT_LOGGING" ] && note "Log of this run: $STARLIGHT_LOG"
unset STARLIGHT_LOGGING STARLIGHT_LOG
# shellcheck disable=SC2086  # WIZARD_ARGS is empty or one fixed word
if [ -e /dev/fd/3 ]; then exec "$WIZARD_DIR/Initialize.command" $WIZARD_ARGS >&3 2>&3 3>&-; fi
exec "$WIZARD_DIR/Initialize.command" $WIZARD_ARGS
