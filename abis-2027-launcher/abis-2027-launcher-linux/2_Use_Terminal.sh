#!/bin/bash
# 2_Use_Terminal.sh - ABiS Lin4Neuro launcher (Linux). Run from a terminal:
#   bash 2_Use_Terminal.sh
# Opens a shell in the running container (started by 2_Start_Lin4Neuro*).
# The lib scripts locate common.sh from $0 themselves.

exec /bin/bash "$(dirname "$0")/lib/open_terminal.sh" "$@"
