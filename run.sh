#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
unset LD_PRELOAD VK_DRIVER_FILES VK_ADD_DRIVER_FILES VK_LAYER_PATH VK_INSTANCE_LAYERS
export LD_LIBRARY_PATH="$root/lib"
export LP_NUM_THREADS=8
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 - "$root" "$tmp/icd.json" <<'PY'
import json,sys,os
with open(sys.argv[2],"w") as f:
    json.dump({"file_format_version":"1.0.0","ICD":{"library_path":os.path.join(sys.argv[1],"lib","libvulkan_lvp.so"),"api_version":"1.3.0"}},f)
PY
export VK_ICD_FILENAMES="$tmp/icd.json"
export VK_DRIVER_FILES="$tmp/icd.json"
mode=${1:-info}
if [[ $# -gt 0 ]]; then shift; fi
case "$mode" in
 info) "$root/bin/vulkaninfo" --summary "$@";;
 cube) "$root/bin/vkcube" "$@";;
 *) exit 2;;
esac
