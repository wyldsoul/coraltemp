# coraltemp

R tools for extracting and mapping NOAA CoralTemp sea-surface temperature data near Looe Key, Florida.

This repository keeps the detailed usage notes in `docs/`. This README is the short path from a fresh clone to running the extractor and optional map script.

## What This Repo Does

- Reads CoralTemp `.nc` and `.nc4` NetCDF files.
- Extracts sea-surface temperature cells around a target point, defaulting to Looe Key.
- Writes a summary CSV, a cell-level CSV, and a Markdown run report.
- Optionally creates an interactive Leaflet map from the cell-level CSV.

Generated files go in `outputs/`. This checkout includes a small example output set from the 1985 test batch so you can inspect the expected CSV, report, and map formats before running the scripts yourself.

## Repository Layout

```text
docs/       Detailed setup and usage documentation
outputs/    Generated CSV, report, and map files
scripts/R/  R extraction and mapping scripts
scripts/sh/ Shell helper scripts
```

## Requirements

- R
- `terra` for SST extraction
- `leaflet` and `htmlwidgets` for the optional map

For platform-specific installation notes, see [docs/install_r_dependencies.md](docs/install_r_dependencies.md).

## Quick Start

Install the required extraction package:

```r
install.packages("terra")
```

Run the extractor from the repository root:

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv
```

To download the small 1985 test batch used by that example, see [docs/download_1985_sst_test.md](docs/download_1985_sst_test.md).

For a full dataset, replace `data/coraltemp_1985_test` with the folder containing your CoralTemp `.nc` or `.nc4` files:

```bash
Rscript scripts/R/extract_looe_key_sst.R --input "path/to/coraltemp_data" -o outputs/looe_key_sst.csv
```

For large runs, use `--resume` so the command can be restarted without duplicating completed files:

```bash
Rscript scripts/R/extract_looe_key_sst.R --input "path/to/coraltemp_data" -o outputs/looe_key_sst.csv --resume
```

The extractor writes:

- `outputs/looe_key_sst.csv`
- `outputs/looe_key_sst_cells.csv`
- `outputs/looe_key_sst_report.md`

For all extractor options, output behavior, resume mode, chunked processing, and Windows/macOS path examples, see [docs/extract_looe_key_sst_usage.md](docs/extract_looe_key_sst_usage.md).

## Example Outputs

The files in `outputs/` are useful as a reference for what a successful run produces:

- `outputs/looe_key_sst_1985.csv`: daily summary table, one row per processed CoralTemp file.
- `outputs/looe_key_sst_1985_cells.csv`: grid-cell table used for checking or mapping the cells behind each daily summary.
- `outputs/looe_key_sst_1985_report.md`: run report with settings, counts, date range, and skipped-file details.
- `outputs/looe_key_sst_map.html`: interactive Leaflet map generated from the cell-level CSV.

These examples come from the 1985 test batch described in [docs/download_1985_sst_test.md](docs/download_1985_sst_test.md). Re-running the extractor or map script may overwrite them unless you choose different output paths.

The map script tries to write a self-contained HTML file. If that succeeds, `outputs/looe_key_sst_map.html` can be shared by itself. If R falls back to a non-self-contained map, it also creates a matching `outputs/looe_key_sst_map_files/` folder; that folder is only needed when the HTML references it.

## Create The Map

Install the optional map packages:

```r
install.packages(c("leaflet", "htmlwidgets"))
```

Run:

```bash
Rscript scripts/R/map.R
```

By default, the map script reads `outputs/looe_key_sst_1985_cells.csv` and writes `outputs/looe_key_sst_map.html`. For custom paths and map details, see [docs/README_LOOE_MAP.md](docs/README_LOOE_MAP.md).

## Notes

- Keep only small example outputs in the repository. Treat full-run CSVs, reports, maps, and logs as generated artifacts.
- The extractor overwrites existing output files by default.
- Use `--resume` for long or interrupted runs.
