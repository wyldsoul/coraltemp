# Looe Key SST Extraction Report

## What this script does

This script reads CoralTemp NetCDF files, extracts the `analysed_sst` sea-surface temperature layer near the Looe Key target point, and writes two CSV files. The summary CSV contains one row per NetCDF file. The cell CSV contains one row per selected grid cell per file.

The script can run on one NetCDF file or on a folder containing many `.nc` or `.nc4` files. Folder inputs are processed in sorted filename order.

## How to run it

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv
```

For a custom data folder, use `--input` and put the path in quotes if it contains spaces.

```bash
Rscript scripts/R/extract_looe_key_sst.R --input "path/to/coraltemp/files" -o outputs/looe_key_sst.csv
```

## Options

| Option | Required | Description |
|---|---:|---|
| `NETCDF_OR_DIR` | one input required | The first argument. Use either one NetCDF file or a folder containing `.nc` / `.nc4` files. Not needed if you use `--input` or `CORALTEMP_DATA_DIR`. |
| `-i`, `--input` | one input required | Alternative to the first argument. This is useful when the data folder path is long or contains spaces. |
| `-o`, `--output` | yes | Path for the summary CSV. This has one row per successfully processed file. |
| `--cells-output` | no | Path for the cell-level CSV. If omitted, the script adds `_cells` to the summary CSV name. |
| `--report` | no | Path for this Markdown report. If omitted, the script adds `_report.md` to the summary CSV name. |
| `--append` | no | Add new rows to existing CSV files. Without this option, existing output files are overwritten to avoid accidental duplicate rows. |
| `--resume` | no | Skip files already listed in the existing summary CSV and append only missing files. Use this after an interrupted long run. |
| `--start-index` | no | First sorted input file to process, using 1-based indexing. Useful for chunked processing. |
| `--end-index` | no | Last sorted input file to process, using 1-based indexing. Useful for chunked processing. |
| `--lat` | no | Target latitude. Default is `24.5453`. |
| `--lon` | no | Target longitude. Default is `-81.4054`. |
| `--radius-deg` | no | Radius around the target point, in degrees. Default is `0.05`. |

## Run settings

- Started: 2026-05-01 16:23:24 EDT
- Finished: 2026-05-01 16:23:28 EDT
- Input path: `data/coraltemp_1985_test`
- Summary CSV: `outputs/looe_key_sst_1985.csv`
- Cell CSV: `outputs/looe_key_sst_1985_cells.csv`
- Report: `outputs/looe_key_sst_1985_report.md`
- Output mode: overwrite
- Report scope: this report describes only this script run.
- Total input files found: 100
- Selected file range: all files
- Target latitude: 24.5453
- Target longitude: -81.4054
- Radius degrees: 0.05

## Result summary

- Files selected for this run: 100
- Files skipped because they were already in the summary CSV: 0
- Files attempted in this run: 100
- Files processed successfully in this run: 100
- Files skipped: 0
- Total selected cell rows: 400
- Total valid cell rows: 400
- Date range: 1985-01-01 to 1985-04-10
- Files with zero valid SST cells: 0
- Mean SST range: 22.2025 to 25.1675 C

## Skipped files

No files were skipped.
