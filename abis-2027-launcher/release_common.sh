# shellcheck shell=bash
# release_common.sh - Shared by make_release.sh, make_macos_tarball.sh,
# make_linux_tarball.sh, make_windows_zip.sh and publish_release.sh. Not meant to be run on its own.
#
# The version is the build date, YYYY.MM.DD, with .2, .3, ... for a second or
# third build on the same day. make_release.sh decides it once and exports
# RELEASE_VERSION / RELEASE_BUILT / RELEASE_COMMIT, so that both archives carry
# the same values; a make_*.sh run on its own fills them in itself.

RELEASE_REPO="kytk/abis-web-2027"
RELEASE_URL="https://github.com/${RELEASE_REPO}/releases"

# Directory of the launcher sources (this file lives next to them).
RELEASE_HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

release_fail() { echo "NG: $*" >&2; exit 1; }

# The image tag configured in the two launchers. They must agree.
release_image_tag() {
    local mac win lin
    mac="$(sed -n 's/^IMAGE_TAG="\(.*\)".*/\1/p' "$RELEASE_HERE/abis-2027-launcher-macos/lib/common.sh")"
    win="$(sed -n "s/^\$Script:ImageTag *= *'\(.*\)'.*/\1/p" "$RELEASE_HERE/abis-2027-launcher-windows/lib/common.ps1")"
    lin="$(sed -n 's/^IMAGE_TAG="\(.*\)".*/\1/p' "$RELEASE_HERE/abis-2027-launcher-linux/lib/common.sh")"
    if [ -z "$mac" ] || [ "$mac" != "$win" ] || [ "$mac" != "$lin" ]; then
        release_fail "image tag differs: macOS ($mac), Windows ($win), Linux ($lin) - see README 'Before distributing' step 1"
    fi
    printf '%s' "$mac"
}

# The download URLs in the launchers (9_Update_launcher) and in INSTALL_*.md
# must be the ones the archives are published at.
release_check_urls() {
    local o url f
    for o in macos linux windows; do
        url="$RELEASE_URL/latest/download/abis-2027-launcher-$o"
        case "$o" in
            windows) url="$url.zip";    f="lib/common.ps1" ;;
            *)       url="$url.tar.gz"; f="lib/common.sh" ;;
        esac
        for f in "abis-2027-launcher-$o/$f" "INSTALL_$o.md"; do
            grep -qF "$url" "$RELEASE_HERE/$f" || release_fail "$f does not have the download URL $url"
        done
    done
}

# Fill in RELEASE_* if make_release.sh did not.
release_init() {
    release_check_urls
    : "${RELEASE_VERSION:=$(date +%Y.%m.%d)}"
    : "${RELEASE_BUILT:=$(date '+%Y-%m-%d %H:%M %Z')}"
    if [ -z "${RELEASE_COMMIT:-}" ]; then
        if RELEASE_COMMIT="$(git -C "$RELEASE_HERE" rev-parse --short HEAD 2>/dev/null)"; then
            # Untracked files count: a launcher folder that was never committed
            # cannot be reproduced from the commit either.
            if [ -n "$(git -C "$RELEASE_HERE" status --porcelain -- . 2>/dev/null)" ]; then
                RELEASE_COMMIT="$RELEASE_COMMIT (dirty)"
            fi
        else
            RELEASE_COMMIT="unknown"
        fi
    fi
    RELEASE_IMAGE="kytk/abis-2027:$(release_image_tag)"
    export RELEASE_VERSION RELEASE_BUILT RELEASE_COMMIT RELEASE_IMAGE
}

# Write VERSION.txt and README.txt into <dir> for <platform> (macos|linux|windows).
#
# VERSION.txt is ASCII only, so that bash 3.2, PowerShell 5.1 and Notepad all
# read it the same way; the launchers take the "version:" line from it.
# README.txt is for participants and is Japanese: UTF-8 without BOM and LF on
# macOS and Linux, UTF-8 with BOM and CRLF on Windows (the same rules as the scripts).
release_write_files() {
    local dir="$1" platform="$2" nl
    [ "$platform" = windows ] && nl=$'\r\n' || nl=$'\n'

    {
        printf 'ABiS Lin4Neuro launcher (%s)%s' "$platform" "$nl"
        printf 'version: %s%s' "$RELEASE_VERSION" "$nl"
        printf 'built:   %s%s' "$RELEASE_BUILT" "$nl"
        printf 'commit:  %s%s' "$RELEASE_COMMIT" "$nl"
        printf 'image:   %s%s' "$RELEASE_IMAGE" "$nl"
        printf 'url:     %s%s' "$RELEASE_URL" "$nl"
    } > "$dir/VERSION.txt"

    local body
    body="$(sed -e "s|@VERSION@|$RELEASE_VERSION|g" \
                -e "s|@BUILT@|$RELEASE_BUILT|g" \
                -e "s|@IMAGE@|$RELEASE_IMAGE|g" \
                -e "s|@URL@|$RELEASE_URL|g" \
                "$RELEASE_HERE/templates/README-$platform.txt")"
    if [ "$platform" = windows ]; then
        { printf '\357\273\277'; printf '%s\n' "$body" | awk '{ printf "%s\r\n", $0 }'; } > "$dir/README.txt"
    else
        printf '%s\n' "$body" > "$dir/README.txt"
    fi
    chmod 644 "$dir/VERSION.txt" "$dir/README.txt"
}

# The "version:" line of a VERSION.txt read from stdin.
release_read_version() {
    sed -n 's/^version:[[:space:]]*//p' | tr -d '\r' | head -1
}

# --- platform tools ----------------------------------------------------------
# The release scripts run on Ubuntu (GNU cp/tar, the usual place since
# 2026-12-20) or on a Mac (BSD cp/tar). Everything platform-specific is here.

release_is_mac() { [ "$(uname)" = Darwin ]; }

# Fail early, with the package to install, if a tool is missing.
release_require_tools() {
    local t missing=""
    for t in git curl zip unzip iconv xxd "$(release_bsdtar_cmd)"; do
        command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
    done
    [ -z "$missing" ] && return 0
    if release_is_mac; then
        release_fail "missing:$missing"
    fi
    # bsdtar is in libarchive-tools, xxd in xxd (older Ubuntu: vim-common).
    release_fail "missing:$missing - on Ubuntu: sudo apt install git curl zip unzip xxd libarchive-tools"
}

# bsdtar: the same libarchive as tar.exe on Windows, used to check that the
# zip extracts as it will for participants. It is "tar" on a Mac.
release_bsdtar_cmd() {
    if release_is_mac; then printf 'tar'; else printf 'bsdtar'; fi
}

# Copy folder <src> to <dst> keeping modes and mtimes but no extended
# attributes: this folder lives in Dropbox, which tags every file
# (com.dropbox.attrs / user.com.dropbox.attrs). BSD cp needs -X for that;
# GNU cp copies xattrs only when asked (--preserve=xattr), so plain
# --preserve=mode,timestamps leaves them behind.
release_copy_tree() {
    if release_is_mac; then
        cp -RXp "$1" "$2"
    else
        cp -R --preserve=mode,timestamps "$1" "$2"
    fi
}

# --- tar.gz archives (macOS and Linux) ----------------------------------------

# release_build_tgz <platform>: build abis-2027-launcher-<platform>.tar.gz
# next to the sources from abis-2027-launcher-<platform>/ and verify it.
# The folder is copied without extended attributes into a staging directory,
# leftovers are dropped, VERSION.txt / README.txt are generated, modes fixed
# (directories and scripts 755, the rest 644) and the copy packed. Owner
# root:0; group wheel:0 for macOS (as a Mac build has always had), root:0 for
# Linux. On Ubuntu GNU tar writes plain ustar, which has no pax headers and so
# no room for xattrs, ACLs or atimes; on a Mac BSD tar is told to leave them out.
release_build_tgz() {
    local platform="$1"
    local name="abis-2027-launcher-$platform"
    local src="$RELEASE_HERE/$name" out="$RELEASE_HERE/$name.tar.gz"
    local group=root
    [ "$platform" = macos ] && group=wheel
    [ -d "$src" ] || release_fail "not found: $src"

    local stage check list
    stage="$(mktemp -d)"
    check="$(mktemp -d)"
    # shellcheck disable=SC2064  # expand now: the locals are gone at EXIT
    trap "rm -rf '$stage' '$check'" EXIT

    release_copy_tree "$src" "$stage/$name"

    # Leftovers from Finder and from test runs of the launcher.
    find "$stage" \( -name .DS_Store -o -name '._*' -o -name abis_check_result.txt -o -name abis_image_history.txt \) -delete

    # Version stamp and the participants' README (not kept in the source folder).
    release_write_files "$stage/$name" "$platform"

    # The working copy is 744, which is fine for the owner, but the archive
    # should not depend on it.
    find "$stage/$name" -type d -exec chmod 755 {} +
    find "$stage/$name" -type f -exec chmod 644 {} +
    find "$stage/$name" -type f \( -name '*.command' -o -name '*.sh' \) -exec chmod 755 {} +

    rm -f "$out"
    if release_is_mac; then
        COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs \
            --uid 0 --gid 0 --uname root --gname "$group" \
            -czf "$out" -C "$stage" "$name"
    else
        tar --format=ustar --no-xattrs --no-acls --no-selinux --sort=name \
            --owner=root:0 --group="$group":0 \
            -czf "$out" -C "$stage" "$name"
    fi

    # --- verify ---
    list="$(tar -tvzf "$out")"
    echo "$list"
    echo

    echo "$list" | grep -q '/\._' && release_fail "AppleDouble (._*) entries in the archive"
    echo "$list" | grep -q 'DS_Store' && release_fail ".DS_Store in the archive"
    echo "$list" | grep -q 'abis_check_result' && release_fail "abis_check_result.txt in the archive"
    echo "$list" | grep -q 'abis_image_history' && release_fail "abis_image_history.txt in the archive"
    echo "$list" | awk '{print $NF}' | grep -qv "^$name\(/\|$\)" && release_fail "entry outside $name/"
    echo "$list" | grep -E '\.(command|sh)$' | grep -qv '^-rwxr-xr-x' && release_fail "script without the executable bit"

    tar -xzf "$out" -C "$check"
    if release_is_mac; then
        [ -z "$(xattr -lr "$check")" ] || release_fail "extended attributes survive extraction"
    else
        # The Mac-side check cannot run here; instead make sure the archive
        # holds no pax extension headers, the only place tar could keep them.
        gzip -dc "$out" | LC_ALL=C grep -aqE 'PaxHeader|SCHILY\.|LIBARCHIVE\.xattr' && \
            release_fail "pax/xattr headers in the archive"
    fi
    [ "$(release_read_version < "$check/$name/VERSION.txt")" = "$RELEASE_VERSION" ] || \
        release_fail "VERSION.txt missing or wrong"

    echo "OK: $out ($(du -h "$out" | cut -f1 | tr -d ' '), version $RELEASE_VERSION, commit $RELEASE_COMMIT)"
    echo "sha256: $(release_sha256 "$out")"
}

release_sha256() {
    if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -d' ' -f1
}
