#!/usr/bin/env bash
set -euo pipefail

# Download a small test batch of NOAA CoralTemp daily SST NetCDF files.
# Defaults to the first 100 files from the 1985 directory.

BASE_URL="https://www.star.nesdis.noaa.gov/pub/socd/mecb/crw/data/5km/v3.1_op/nc/v1.0/daily/sst/1985/"
COUNT="${COUNT:-100}"
OUT_DIR="${OUT_DIR:-data/coraltemp_1985_test}"
DRY_RUN="${DRY_RUN:-0}"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  cat <<'USAGE'
Usage:
  bash scripts/sh/download_1985_sst_test.sh

Environment variables:
  COUNT=100                         Number of .nc files to download
  OUT_DIR=data/coraltemp_1985_test  Output directory
  DRY_RUN=1                         Print selected URLs without downloading

Examples:
  DRY_RUN=1 bash scripts/sh/download_1985_sst_test.sh
  COUNT=100 bash scripts/sh/download_1985_sst_test.sh
  COUNT=10 OUT_DIR=data/test_10 bash scripts/sh/download_1985_sst_test.sh
USAGE
  exit 0
fi

mkdir -p "$OUT_DIR"

echo "Listing files from:"
echo "  $BASE_URL"
echo

FILE_LIST="$(mktemp)"
trap 'rm -f "$FILE_LIST"' EXIT

curl -fsSL "$BASE_URL" |
  grep -Eo 'href="[^"]+\.nc"' |
  sed -E 's/^href="//; s/"$//' |
  sort |
  head -n "$COUNT" > "$FILE_LIST"

FILE_COUNT="$(wc -l < "$FILE_LIST" | tr -d ' ')"

if [[ "$FILE_COUNT" -eq 0 ]]; then
  echo "No .nc files found at $BASE_URL" >&2
  exit 1
fi

echo "Selected $FILE_COUNT files."
echo "Output directory: $OUT_DIR"
echo

if [[ "$DRY_RUN" == "1" ]]; then
  while IFS= read -r file; do
    echo "${BASE_URL}${file}"
  done < "$FILE_LIST"
  exit 0
fi

while IFS= read -r file; do
  url="${BASE_URL}${file}"
  dest="${OUT_DIR}/${file}"

  if [[ -s "$dest" ]]; then
    echo "Already exists: $dest"
    continue
  fi

  echo "Downloading: $file"
  curl -fL --retry 3 --retry-delay 2 --continue-at - --output "$dest" "$url"
done < "$FILE_LIST"

echo
echo "Done. Downloaded files are in: $OUT_DIR"
