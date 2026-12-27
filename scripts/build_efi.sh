#!/bin/bash
# Assemble an OpenCore EFI for Macmini8,1 + FeatureUnlock from official releases.
# Usage: scripts/build_efi.sh [output_dir]
# Default output: build/EFI
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/build/EFI}"

OC_VER="1.0.8"
LILU_VER="1.7.2"
FU_VER="1.1.8"

OC_URL="https://github.com/acidanthera/OpenCorePkg/releases/download/${OC_VER}/OpenCore-${OC_VER}-RELEASE.zip"
LILU_URL="https://github.com/acidanthera/Lilu/releases/download/${LILU_VER}/Lilu-${LILU_VER}-RELEASE.zip"
FU_URL="https://github.com/acidanthera/FeatureUnlock/releases/download/${FU_VER}/FeatureUnlock-${FU_VER}-RELEASE.zip"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fetch() {
  local url="$1" out="$2"
  if [ ! -f "$out" ]; then
    echo "Downloading $(basename "$out") ..."
    curl -fL --retry 3 --retry-delay 2 -o "$out" "$url"
  fi
}

mkdir -p "$OUT/BOOT" "$OUT/OC/Drivers" "$OUT/OC/Kexts"
rm -rf "$OUT/BOOT" "$OUT/OC/Drivers" "$OUT/OC/Kexts"
mkdir -p "$OUT/BOOT" "$OUT/OC/Drivers" "$OUT/OC/Kexts"

fetch "$OC_URL" "$TMP/OpenCore.zip"
unzip -q -o "$TMP/OpenCore.zip" -d "$TMP/oc"
cp "$TMP/oc/X64/EFI/BOOT/BOOTx64.efi" "$OUT/BOOT/"
cp "$TMP/oc/X64/EFI/OC/OpenCore.efi" "$OUT/OC/"
cp "$TMP/oc/X64/EFI/OC/Drivers/OpenRuntime.efi" "$OUT/OC/Drivers/"

fetch "$LILU_URL" "$TMP/Lilu.zip"
unzip -q -o "$TMP/Lilu.zip" -d "$TMP/lilu"
cp -R "$TMP/lilu/Lilu.kext" "$OUT/OC/Kexts/"

fetch "$FU_URL" "$TMP/FeatureUnlock.zip"
unzip -q -o "$TMP/FeatureUnlock.zip" -d "$TMP/fu"
cp -R "$TMP/fu/FeatureUnlock.kext" "$OUT/OC/Kexts/"

cp "$ROOT/efi/config.plist" "$OUT/OC/config.plist"
find "$OUT" -name '._*' -o -name '.DS_Store' | xargs -I{} rm -f {} 2>/dev/null || true

echo "EFI built at: $OUT"
find "$OUT" -type f | sort
