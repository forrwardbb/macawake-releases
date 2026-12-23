#!/bin/zsh
# MacAwake installer. Run it with the command you received from the maintainer.
# Everything is inside functions and starts from the last line: a download cut off halfway does nothing.
set -euo pipefail

CERT_SHA1='6E2B6EC37EE43776766F7EB586F9FD9DB5691AA4'
ZIP_URL='https://github.com/forrwardbb/macawake-releases/releases/latest/download/MacAwake.zip'
APP_DIR='/Applications'
BUNDLE_ID='io.anton.macawake'
REQUIREMENT="identifier \"$BUNDLE_ID\" and certificate leaf = H\"$CERT_SHA1\""
VERSION_RE='^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$'

die() { print -u2 -- "MacAwake installer: $*"; exit 1; }

# Hardened runtime: bit CS_RUNTIME (0x10000) on the single CodeDirectory line.
runtime_bit_set() {
    local out cd_lines hex
    out="$(/usr/bin/codesign -d -vv "$1" 2>&1)"
    cd_lines="$(print -r -- "$out" | /usr/bin/grep -c '^CodeDirectory ' || true)"
    [[ "$cd_lines" == 1 ]] || return 1
    hex="$(print -r -- "$out" | /usr/bin/awk '/^CodeDirectory /{ if (match($0, /flags=0x[0-9a-f]+/)) { print substr($0, RSTART+8, RLENGTH-8); exit } }')"
    [[ -n "$hex" ]] && (( (0x$hex & 0x10000) != 0 ))
}

bundle_version() {
    /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$1/Contents/Info.plist" 2>/dev/null || true
}

# version_older A B: true when A < B. Both are X.Y.Z.
version_older() {
    local -a a b
    local i
    a=("${(@s:.:)1}")
    b=("${(@s:.:)2}")
    for i in 1 2 3; do
        (( 10#${a[i]} < 10#${b[i]} )) && return 0
        (( 10#${a[i]} > 10#${b[i]} )) && return 1
    done
    return 1
}

# The only thing that makes a build ours: it is signed with the release key whose fingerprint
# is written above. The checksum file in the release cannot prove that; this can.
verify_bundle() {
    local app="$1"
    [[ -d "$app" && ! -L "$app" ]] || die "MacAwake.app is missing from the download."
    /usr/bin/codesign --verify --strict -R="$REQUIREMENT" "$app" 2>/dev/null \
        || die "this build is NOT signed with the MacAwake release key. Nothing was installed. Tell the maintainer."
    runtime_bit_set "$app" || die "this build has no hardened runtime. Nothing was installed. Tell the maintainer."
    [[ "$(bundle_version "$app")" =~ $VERSION_RE ]] || die "this is not a release build. Nothing was installed."
}

install_bundle() {
    local new="$1" target="$APP_DIR/MacAwake.app" want have
    want="$(bundle_version "$new")"
    if [[ -d "$target" ]]; then
        have="$(bundle_version "$target")"
        if [[ "$have" =~ $VERSION_RE ]] && version_older "$want" "$have"; then
            die "MacAwake $have is installed and the download is older ($want). Nothing was changed."
        fi
    fi
    [[ -d "$APP_DIR" && -w "$APP_DIR" ]] || die "cannot write to $APP_DIR. Ask an administrator of this Mac."
    if [[ "$APP_DIR" == /Applications ]]; then
        /usr/bin/pkill -x MacAwake || true
        for _ in {1..25}; do /usr/bin/pgrep -qx MacAwake || break; /bin/sleep 0.2; done
    fi
    /bin/rm -rf "$target.new"
    /usr/bin/ditto "$new" "$target.new"
    /bin/rm -rf "$target"
    /bin/mv "$target.new" "$target"
    verify_bundle "$target"
    print -- "Installed MacAwake $want in $APP_DIR."
}

main() {
    export PATH=/usr/bin:/bin:/usr/sbin:/sbin
    print -- "MacAwake installer: downloading the latest release"
    local tmp
    tmp="$(/usr/bin/mktemp -d)"
    trap "/bin/rm -rf '$tmp'" EXIT
    /usr/bin/curl --proto '=https' --proto-redir '=https' --tlsv1.2 --fail --silent --show-error --location \
        --max-time 300 --max-filesize 52428800 --output "$tmp/MacAwake.zip" "$ZIP_URL" \
        || die "download failed. Check the network and run the same command again."
    /usr/bin/ditto -x -k "$tmp/MacAwake.zip" "$tmp/unpacked" || die "the download is not a zip archive."
    verify_bundle "$tmp/unpacked/MacAwake.app"
    install_bundle "$tmp/unpacked/MacAwake.app"
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
        -f "$APP_DIR/MacAwake.app" || true
    print -- "First time: click the red icon in the menu bar, press Start, allow Accessibility when macOS asks."
    print -- "If MacAwake is not in the Accessibility list, press + there and choose it in Applications."
    print -- "After an update the icon must turn green by itself. If it is orange, do NOT allow Accessibility"
    print -- "again: tell the maintainer. It means the build was signed with a different key."
    /usr/bin/env -i /usr/bin/open "$APP_DIR/MacAwake.app"
}

main "$@"
