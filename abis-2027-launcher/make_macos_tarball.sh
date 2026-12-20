#!/bin/bash
# make_macos_tarball.sh - Build abis-2027-launcher-macos.tar.gz for distribution.
#
# Participants fetch the archive with curl and unpack it with tar (see
# INSTALL_macos.md). Neither sets com.apple.quarantine, so Gatekeeper never
# blocks the .command files - but only if the archive itself carries no
# extended attributes. macOS tar stores them by default (as ._* entries), and
# this folder lives in Dropbox, which tags every file with com.dropbox.attrs.
# The files are therefore copied without attributes into a staging directory,
# given fixed permissions and packed from there. On Ubuntu the archive is
# written in plain ustar format, which has no place for attributes at all.
#
# VERSION.txt and README.txt are generated into the archive (see
# release_common.sh); they are never written into the source folder.
#
# Normally run through make_release.sh, which builds all archives with the
# same version. Run on Ubuntu or a Mac, from anywhere:  ./make_macos_tarball.sh

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"

# shellcheck source=release_common.sh
. "$HERE/release_common.sh"
release_init

# Staging, packing and verification: release_build_tgz in release_common.sh.
release_build_tgz macos
