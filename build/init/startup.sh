#!/bin/bash
# Shared Folder Setup - Cross-platform (Windows/macOS/Linux)
# Author: K. Nemoto
# Version: 1.0.21

echo "=== Setting up shared folder ==="

# chown only when brain cannot write to the share (LOG.md 19).
# - Docker Desktop (macOS/Windows) already presents the share as writable,
#   and "chown -R" there walks every file through VirtioFS/drvfs: with DICOM
#   data in the share it took minutes, and the HEALTHCHECK timed out before
#   supervisord started.
# - Native Linux with uid 1000 is writable too, so the host files keep their
#   owner.
# - Native Linux with another uid needs the chown, which really changes the
#   host owner to uid 1000; the Linux launcher warns about this.
if [[ -d /home/brain/share ]]; then
    if su brain -s /bin/sh -c 'test -w /home/brain/share'; then
        echo "Shared folder is writable by brain; no chown needed"
    else
        echo "Shared folder is not writable by brain; changing owner to brain (uid 1000)..."
        chown -R brain:brain /home/brain/share 2>/dev/null || true
    fi
    echo "Shared folder is ready: /home/brain/share"
else
    echo "INFO: No shared folder configured"
fi

echo "=== Starting container ==="
exec su - brain -c "/usr/local/bin/entrypoint.sh < /dev/null"
