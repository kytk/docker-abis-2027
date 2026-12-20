#!/bin/bash
# 2_Start_Lin4Neuro_GPU.sh - ABiS Lin4Neuro launcher (Linux), with the NVIDIA
# GPU passed into the container. Run from a terminal:
#   bash 2_Start_Lin4Neuro_GPU.sh [share-folder]
# Needs the NVIDIA driver and the NVIDIA Container Toolkit on this PC.
# Same as 2_Start_Lin4Neuro.sh otherwise; ABIS_GPU tells start_lin4neuro.sh
# to add "--gpus all". No cd here: a relative share-folder argument must stay
# relative to the caller's directory.

ABIS_GPU=1 exec /bin/bash "$(dirname "$0")/lib/start_lin4neuro.sh" "$@"
