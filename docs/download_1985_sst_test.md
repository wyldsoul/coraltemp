# Downloading the 1985 SST Test Batch

The helper script `scripts/sh/download_1985_sst_test.sh` downloads a small test set of NOAA CoralTemp daily SST NetCDF files from the 1985 data directory.

Use this script when you want a local test dataset before running the extractor on a full CoralTemp archive.

## What It Downloads

By default, the script:

- Lists `.nc` files from the NOAA CoralTemp 1985 SST directory.
- Selects the first 100 files in sorted filename order.
- Downloads them into `data/coraltemp_1985_test`.
- Skips files that already exist and are not empty.
- Uses `curl --continue-at -` so interrupted downloads can continue.

The source URL is set inside the script:

```text
https://www.star.nesdis.noaa.gov/pub/socd/mecb/crw/data/5km/v3.1_op/nc/v1.0/daily/sst/1985/
```

## Requirements

This script is for macOS, Linux, Git Bash, WSL, or another shell environment with:

- `bash`
- `curl`
- `grep`
- `sed`
- `sort`
- `head`
- `wc`

On Windows, run it from Git Bash or WSL. In plain PowerShell, use Git Bash or WSL instead of running this shell script directly.

## Basic Use

From the repository root, run:

```bash
bash scripts/sh/download_1985_sst_test.sh
```

When it finishes, the test files are in:

```text
data/coraltemp_1985_test
```

Then run the extractor:

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv
```

## Preview Before Downloading

Use `DRY_RUN=1` to print the selected URLs without downloading files:

```bash
DRY_RUN=1 bash scripts/sh/download_1985_sst_test.sh
```

This is useful for confirming that NOAA is reachable and that the script is selecting the files you expect.

## Change The Number Of Files

Use `COUNT` to choose how many files to download:

```bash
COUNT=10 bash scripts/sh/download_1985_sst_test.sh
```

The default is:

```text
COUNT=100
```

## Change The Output Directory

Use `OUT_DIR` to write the downloaded files somewhere else:

```bash
COUNT=10 OUT_DIR=data/test_10 bash scripts/sh/download_1985_sst_test.sh
```

If the output directory does not exist, the script creates it.

## Restarting An Interrupted Download

Run the same command again:

```bash
bash scripts/sh/download_1985_sst_test.sh
```

The script skips non-empty files that already exist. For a partially downloaded file, `curl --continue-at -` attempts to continue the download instead of starting over.

## Notes

- This script downloads a test batch, not the full CoralTemp archive.
- Downloaded NetCDF files can be large and should not be committed to Git.
- If NOAA changes the directory listing format or URL, the file-listing step may need to be updated.
