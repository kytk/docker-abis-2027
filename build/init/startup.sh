#!/bin/bash
# Shared Folder Setup - Cross-platform (Windows/macOS/Linux)
# Author: K. Nemoto
# Version: 1.0.20

echo "=== Setting up shared folder ==="

# No chown here. "chown -R" on the share walked every file through the
# Docker Desktop bind mount (VirtioFS on macOS, drvfs on Windows), which took
# minutes once DICOM data was placed in the share, so the HEALTHCHECK timed
# out before supervisord started (LOG.md 19). Docker Desktop already presents
# shared files as accessible to brain, and on native Linux chown would
# rewrite ownership on the host.
if [[ -d /home/brain/share ]]; then
    echo "Shared folder is ready: /home/brain/share"
else
    echo "INFO: No shared folder configured"
fi

echo "=== Starting container ==="
exec su - brain -c "/usr/local/bin/entrypoint.sh < /dev/null"
