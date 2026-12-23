#!/bin/bash
# Checks this Mac and this project, then downloads QUARE from its GitHub release, verifies it and copies it to
# /Applications. It is the download step of agent.md. Read it before you run it.
#
#   setup-quare.sh --check   [--project DIR]     Only the checks. No network, writes nothing.
#   setup-quare.sh --dry-run [--project DIR]     The checks, plus what would be downloaded and where it would go.
#   setup-quare.sh --install [--project DIR]     Does it.
#
#   --dest DIR   Where QUARE.app goes. Default /Applications, the only place agents look for it. Others are for testing.
#   --dmg FILE   For testing: a local DMG instead of the download. It must match the published release all the same.
#
# It never uses sudo, never replaces an existing QUARE.app, never turns off a macOS check, doesn't touch the project,
# and doesn't open QUARE. Exit codes: 0 done, 1 stopped (the reason starts with "STOP:"), 2 wrong usage.

set -u

REPO="miguelangelxramirez/quare-mcp"
BUNDLE_ID="com.quare.app"
TEAM_ID="2BYX29N42C"
MIN_MACOS="15.6"

MODE="" PROJECT="$PWD" DEST="/Applications" DMG="" TMP="" MOUNTED="" STAGE=""

say()  { printf '%s\n' "$*"; }
ok()   { printf 'ok    %s\n' "$*"; }
note() { printf 'note  %s\n' "$*"; }
stop() { printf 'STOP: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

cleanup() {
  [ -n "$MOUNTED" ] && /usr/bin/hdiutil detach "$MOUNTED" -quiet >/dev/null 2>&1
  [ -n "$STAGE" ] && [ -d "$STAGE" ] && rm -rf "$STAGE"
  # Never deletes through a DMG that is still mounted.
  [ -n "$TMP" ] && [ ! -d "$TMP/mnt/QUARE.app" ] && rm -rf "$TMP"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

while [ $# -gt 0 ]; do
  case "$1" in
    --check|--dry-run|--install) [ -z "$MODE" ] || usage; MODE="${1#--}" ;;
    --project|--dest|--dmg)
      [ $# -ge 2 ] && [ -n "$2" ] || usage
      case "$1" in --project) PROJECT="$2" ;; --dest) DEST="$2" ;; --dmg) DMG="$2" ;; esac
      shift ;;
    *) usage ;;
  esac
  shift
done
[ -n "$MODE" ] || usage

# version_ge A B: is version A the same as B or newer?
version_ge() {
  awk -v a="$1" -v b="$2" 'BEGIN { n=split(a,x,"."); m=split(b,y,"."); if (m>n) n=m
    for (i=1;i<=n;i++) { if (x[i]+0>y[i]+0) exit 0; if (x[i]+0<y[i]+0) exit 1 } exit 0 }'
}

plist() { /usr/bin/plutil -extract "$2" raw -o - "$1/Contents/Info.plist" 2>/dev/null; }

# verify_app PATH: QUARE's own identifier and developer team, an intact signature, and accepted by Gatekeeper.
verify_app() {
  local req out
  req="=anchor apple generic and identifier \"$BUNDLE_ID\" and certificate leaf[subject.OU] = \"$TEAM_ID\""
  /usr/bin/codesign --verify --deep --strict -R "$req" "$1" 2>/dev/null || { say "its signature is not QUARE's, or a file in it changed"; return 1; }
  out="$(/usr/sbin/spctl --assess --type execute --verbose=2 "$1" 2>&1)" || { say "Gatekeeper rejects it"; return 1; }
  case "$out" in *"override="*) say "Gatekeeper is turned off on this Mac, so it can't be checked"; return 1 ;; esac
}

check_mac() {
  local v dir="" x xv
  v="$(sw_vers -productVersion)"
  version_ge "$v" "$MIN_MACOS" || stop "This Mac has macOS $v. QUARE needs macOS $MIN_MACOS or later."
  ok "macOS $v"
  # sysctl, not uname: uname says x86_64 in a terminal running under Rosetta.
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = "1" ] || stop "This Mac has an Intel processor. QUARE needs Apple silicon."
  ok "Apple silicon"

  # Like QUARE: the selected Xcode, or a full one in /Applications if only the Command Line Tools are selected.
  for x in "${DEVELOPER_DIR:-}" "$(xcode-select -p 2>/dev/null)" /Applications/Xcode*.app/Contents/Developer; do
    if [ -n "$x" ] && [ -d "$x/Platforms/iPhoneOS.platform" ]; then dir="$x"; break; fi
  done
  [ -n "$dir" ] || stop "Xcode is not installed (the Command Line Tools are not enough). Get it from the Mac App Store, open it once and run this again."
  xv="$(DEVELOPER_DIR="$dir" xcodebuild -version 2>/dev/null | head -1)"
  [ -n "$xv" ] || stop "Xcode is installed but does not run. Open it once, let it finish installing its components and run this again."
  DEVELOPER_DIR="$dir" xcodebuild -license check >/dev/null 2>&1 || stop "The Xcode license is not accepted. Open Xcode once and accept it."
  ok "$xv"
}

check_project() {
  local dir list p pb found="" unclear="" mac="" hint=""
  dir="$(cd "$PROJECT" 2>/dev/null && pwd -P)" || stop "The project folder does not exist: $PROJECT"
  [ "$dir" != "/" ] && [ "$dir" != "$(cd "$HOME" && pwd -P)" ] || stop "This is not a project folder: $dir. Open your iOS app's folder and run this from there."

  # Same places QUARE looks: 6 levels, skipping dependencies, build output and the folders of other platforms.
  list="$(find "$dir" -maxdepth 7 \( -name '.?*' -o -name node_modules -o -name Pods -o -name DerivedData -o -name build \
      -o -name Carthage -o -name SourcePackages -o -name macos -o -name android -o -name windows -o -name linux -o -name web \) \
      -prune -o \( -name '*.xcodeproj' -o -name '*.xcworkspace' \) -prune -print 2>/dev/null | sort)"

  while IFS= read -r p; do
    [ -n "$p" ] || continue
    pb="$p/project.pbxproj"
    if [ ! -f "$pb" ]; then unclear="${unclear:-$p}"; continue; fi
    grep -q 'com\.apple\.product-type\.application"' "$pb" || continue
    if grep -qE 'iphoneos|IPHONEOS_DEPLOYMENT_TARGET' "$pb"; then found="${found:-$p}"
    elif grep -q 'SDKROOT = macosx' "$pb"; then mac="${mac:-$p}"
    else unclear="${unclear:-$p}"; fi
  done <<EOF
$list
EOF

  if [ -n "$found" ]; then ok "iOS app project: ${found#"$dir"/}"; return; fi
  [ -z "$mac" ] || stop "${mac#"$dir"/} is a Mac app. QUARE works with iOS apps."
  if [ -n "$unclear" ]; then note "found ${unclear#"$dir"/}, but can't tell if it builds an iOS app. Confirm it before going on."; return; fi

  if [ -f "$dir/pubspec.yaml" ]; then hint="It looks like Flutter without its ios folder: flutter create --platforms=ios ."
  elif grep -q '"expo"' "$dir/package.json" 2>/dev/null; then hint="It looks like Expo without its ios folder: npx expo prebuild --platform ios"
  elif grep -q '"@capacitor/core"' "$dir/package.json" 2>/dev/null; then hint="It looks like Capacitor without its ios folder: npx cap add ios, then npx cap sync ios"
  elif [ -f "$dir/project.yml" ] || [ -f "$dir/project.yaml" ]; then hint="It looks like XcodeGen: xcodegen generate"
  elif [ -f "$dir/Project.swift" ]; then hint="It looks like Tuist: tuist generate --no-open"
  fi
  stop "No Xcode project with an iOS app in $dir.${hint:+ $hint (this changes the project: ask first)}"
}

# Sets INSTALLED to its version, or stops if something else is there.
INSTALLED=""
check_existing() {
  local app="$DEST/QUARE.app" why
  [ -e "$app" ] || [ -L "$app" ] || return 0
  why="$(verify_app "$app")" || stop "$app already exists and $why. Nothing was changed. Ask the person what it is."
  INSTALLED="$(plist "$app" CFBundleShortVersionString)"
  ok "QUARE $INSTALLED is already installed and its signature is right. It stays as it is."
}

NAME="" SIZE="" SHA="" URL=""
read_release() {
  local json info
  json="$(curl -fsSL --proto '=https' --max-time 30 -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$REPO/releases/latest")" \
    || stop "GitHub did not answer. Check the connection, or try again in an hour if it limits requests."
  info="$(/usr/bin/osascript -l JavaScript -e 'function run(a) {
      const d = JSON.parse(a[0]).assets.filter(x => x.name.endsWith(".dmg"));
      return d.length === 1 ? [d[0].name, d[0].size, d[0].digest, d[0].browser_download_url].join(" ") : "";
    }' "$json" 2>/dev/null)"
  read -r NAME SIZE SHA URL <<EOF
$info
EOF
  SHA="${SHA#sha256:}"
  [[ "$NAME" =~ ^QUARE-[0-9.]+-[0-9]+\.dmg$ && "$SIZE" =~ ^[0-9]+$ && "$SHA" =~ ^[0-9a-f]{64}$ \
     && "$URL" == "https://github.com/$REPO/releases/download/"*"/$NAME" ]] \
    || stop "The latest release does not list one DMG with its size and SHA-256. Nothing was downloaded."
}

install_app() {
  local file app min why got
  TMP="$(mktemp -d "${TMPDIR:-/tmp}/quare-setup.XXXXXX")" || stop "Could not create a temporary folder."
  if [ -n "$DMG" ]; then file="$DMG"
  else
    file="$TMP/$NAME"
    say "Downloading $NAME…"
    curl -fsSL --proto '=https' --max-time 600 -o "$file" "$URL" || stop "The download failed. Nothing was installed."
  fi
  got="$(stat -f %z "$file" 2>/dev/null)"
  [ "$got" = "$SIZE" ] || stop "The DMG has ${got:-0} bytes and the release says $SIZE. Nothing was installed."
  [ "$(shasum -a 256 "$file" | cut -d' ' -f1)" = "$SHA" ] || stop "The DMG's SHA-256 is not the one the release publishes. Nothing was installed."
  ok "size and SHA-256 match the release"

  mkdir "$TMP/mnt"
  /usr/bin/hdiutil attach "$file" -readonly -nobrowse -noautoopen -mountpoint "$TMP/mnt" -quiet || stop "The DMG could not be opened. Nothing was installed."
  MOUNTED="$TMP/mnt"
  app="$TMP/mnt/QUARE.app"
  [ -d "$app" ] || stop "There is no QUARE.app in the DMG. Nothing was installed."
  why="$(verify_app "$app")" || stop "The downloaded QUARE.app can't be trusted: $why. Nothing was installed."
  ok "signed by QUARE's developer (team $TEAM_ID) and accepted by Gatekeeper"
  min="$(plist "$app" LSMinimumSystemVersion)"
  version_ge "$(sw_vers -productVersion)" "${min:-0}" || stop "This version of QUARE needs macOS $min. Nothing was installed."

  # Copy next to the destination, check the copy, then rename: a half-copied app is never left as QUARE.app.
  STAGE="$(mktemp -d "$DEST/.quare-setup.XXXXXX")" || stop "Could not write in $DEST. Nothing was installed."
  /usr/bin/ditto "$app" "$STAGE/QUARE.app" || stop "Could not copy to $DEST. Nothing was installed."
  why="$(verify_app "$STAGE/QUARE.app")" || stop "The copy is not right: $why. Nothing was installed."
  [ ! -e "$DEST/QUARE.app" ] && [ ! -L "$DEST/QUARE.app" ] || stop "$DEST/QUARE.app appeared meanwhile. It was not replaced."
  mv "$STAGE/QUARE.app" "$DEST/QUARE.app" || stop "Could not move QUARE.app to $DEST."
  ok "QUARE $(plist "$DEST/QUARE.app" CFBundleShortVersionString) installed in $DEST"
}

check_mac
check_project
check_existing

if [ -z "$INSTALLED" ]; then
  [ -d "$DEST" ] || stop "$DEST does not exist."
  [ -w "$DEST" ] || stop "This user can't write in $DEST. Someone with an administrator account has to install QUARE (no sudo here)."
  if [ "$MODE" = check ]; then
    say "QUARE is not installed yet."
  else
    read_release
    say "Release:     $NAME ($SIZE bytes)"
    say "From:        $URL"
    say "SHA-256:     $SHA"
    say "Destination: $DEST/QUARE.app"
    if [ "$MODE" = install ]; then install_app; else say "Dry run: nothing was downloaded or copied."; fi
  fi
fi
[ "$DEST" = /Applications ] || note "agents look for QUARE in /Applications, not in $DEST"
say "Done."
