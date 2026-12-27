#!/bin/bash
# Copy the built EFI folder to a USB EFI partition and bless it for one-shot boot.
#
# IMPORTANT: run from recoveryOS Terminal (root), NOT from normal macOS.
# In normal macOS with SIP enabled, bless fails with:
#   Could not set boot device property: 0xe00002e2
# In recoveryOS it succeeds and writes efi-boot-next (one-shot).
#
# Usage (recoveryOS Terminal):
#   bash /path/to/repo/scripts/prep_bless.sh [EFI_DEV] [SOURCE_EFI_DIR]
# Example:
#   bash /Volumes/OPENCORE/scripts/prep_bless.sh disk2s1 /Volumes/OPENCORE/EFI
set -euo pipefail

EFI_DEV="${1:-disk2s1}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${2:-$ROOT/build/EFI}"
LOG="/tmp/oc-efi-prep.log"

: > "$LOG"
exec >>"$LOG" 2>&1
set -x

[ -f "$SRC/BOOT/BOOTx64.efi" ] || { echo "Missing $SRC/BOOT/BOOTx64.efi"; exit 1; }

diskutil mount "/dev/$EFI_DEV" || true
sleep 1
[ -d /Volumes/EFI ] || { echo "NO_EFI_MOUNT"; exit 1; }

rm -f /Volumes/EFI/opencore-*.txt /Volumes/EFI/panic-*.txt
rm -rf /Volumes/EFI/EFI
COPYFILE_DISABLE=1 cp -R "$SRC" /Volumes/EFI/EFI
find /Volumes/EFI -name '._*' -delete 2>/dev/null || true
sync

ls -la /Volumes/EFI/EFI /Volumes/EFI/EFI/OC
/usr/sbin/bless --mount /Volumes/EFI --file /Volumes/EFI/EFI/BOOT/BOOTx64.efi --setBoot --nextonly --verbose
echo "BLESS_EXIT=$?"
echo DONE
