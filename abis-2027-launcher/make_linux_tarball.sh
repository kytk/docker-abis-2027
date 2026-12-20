#!/bin/bash
# make_linux_tarball.sh - Build abis-2027-launcher-linux.tar.gz for distribution.
#
# Participants fetch the archive with curl and unpack it with tar (see
# INSTALL_linux.md). Linux needs none of the workarounds of the other two
# archives (quarantine, Mark of the Web, encodings), but the archive is built
# the same way as the macOS one so that it, too, carries VERSION.txt and
# README.txt, has fixed modes and no Dropbox attributes or leftovers.
#
# Normally run through make_release.sh, which builds all archives with the
# same version. Run on Ubuntu or a Mac, from anywhere:  ./make_linux_tarball.sh

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"

# shellcheck source=release_common.sh
. "$HERE/release_common.sh"
release_init

# Staging, packing and verification: release_build_tgz in release_common.sh.
release_build_tgz linux
