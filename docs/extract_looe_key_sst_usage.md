# Running `extract_looe_key_sst.R`

This script reads CoralTemp NetCDF files and extracts sea-surface temperature near the Looe Key target point.

It writes:

- A summary CSV with one row per successfully processed NetCDF file.
- A cell-level CSV with one row per selected grid cell per file.
- A Markdown report describing the run, skipped files, output paths, and command options.

Project scripts are in `scripts/`, documentation is in `docs/`, and generated results are written to `outputs/`.

## Recommended command

From the project folder, run:

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv
```

For the full dataset, replace `data/coraltemp_1985_test` with the folder containing all CoralTemp `.nc` or `.nc4` files.

For a long run, especially from an external hard drive, use `--resume`:

```bash
Rscript scripts/R/extract_looe_key_sst.R --input "path/to/coraltemp_data" -o outputs/looe_key_sst.csv --resume
```

If the script stops because the computer sleeps, loses power, or the external drive disconnects, run the same command again. Files already listed in the summary CSV are skipped.

## Using a custom data folder

The input data folder can be supplied like this:

```bash
Rscript scripts/R/extract_looe_key_sst.R --input data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv
```

Use quotes around paths that contain spaces.

macOS or Linux example:

```bash
Rscript scripts/R/extract_looe_key_sst.R \
  --input "/Users/name/Documents/coraltemp_data" \
  --output outputs/looe_key_sst.csv
```

Windows PowerShell example:

```powershell
Rscript scripts/R/extract_looe_key_sst.R `
  --input "C:/Users/name/Documents/coraltemp_data" `
  --output outputs/looe_key_sst.csv
```

Windows also accepts backslashes, but forward slashes are often easier to use in R commands:

```powershell
--input "C:/Users/name/Documents/coraltemp_data"
```

External drives on Windows usually appear as drive letters. Use the drive letter assigned on that computer:

```powershell
Rscript scripts/R/extract_looe_key_sst.R `
  --input "E:/coraltemp_data" `
  --output outputs/looe_key_sst.csv `
  --resume
```

You can also set the data folder once with the `CORALTEMP_DATA_DIR` environment variable, then omit the input path from the command.

macOS or Linux:

```bash
export CORALTEMP_DATA_DIR="/Users/name/Documents/coraltemp_data"
Rscript scripts/R/extract_looe_key_sst.R -o outputs/looe_key_sst.csv
```

Windows PowerShell:

```powershell
$env:CORALTEMP_DATA_DIR = "C:/Users/name/Documents/coraltemp_data"
Rscript scripts/R/extract_looe_key_sst.R -o outputs/looe_key_sst.csv
```

## Output files

If the command above is used, the script writes:

- `outputs/looe_key_sst_1985.csv`
- `outputs/looe_key_sst_1985_cells.csv`
- `outputs/looe_key_sst_1985_report.md`

`outputs/looe_key_sst_1985.csv` is the summary CSV. It has one row per successfully processed NetCDF file, usually one row per date. This is the file to use for most analysis, such as plotting daily Looe Key SST over time. It includes the date, number of selected grid cells, number of valid grid cells, mean SST, minimum SST, maximum SST, and source filename.

`outputs/looe_key_sst_1985_cells.csv` is the cell-level CSV. It has one row per selected grid cell per NetCDF file. If the extraction radius selects four grid cells, then each date usually contributes four rows. This file is useful for checking the individual grid cells behind each daily summary, mapping the extracted cells, troubleshooting missing values, or recalculating a different summary statistic later.

`outputs/looe_key_sst_1985_report.md` is the run report. It describes the command options, records the input and output paths, summarizes how many files were found and processed, and lists skipped files with the reason they were skipped.

## Important behavior

By default, the script overwrites existing output files. This prevents accidental duplicate rows if the same command is run twice.

Use `--resume` for interrupted long runs. Resume mode reads the existing summary CSV, checks the `source_file` column, skips files that are already present, and appends only missing files. This is the safest way to continue after a crash, sleep event, or disconnected external drive.

Use `--append` only when you intentionally want to add rows to existing CSV files without checking for already processed files. For most long runs, use `--resume` instead.

If `--resume` finds an existing summary CSV but no matching cell-level CSV, the script stops. This prevents a partial output set where the summary says a file was processed but the cell-level rows are missing.

Resume mode uses the NetCDF filename stored in `source_file`. Keep filenames unique across chunks that write into the same output CSV.

## Long runs and resume mode

A full CoralTemp run can involve thousands of files. For a 15,000-file run, assume the job may need to be restarted.

Recommended Windows PowerShell command:

```powershell
Rscript scripts/R/extract_looe_key_sst.R `
  --input "E:/coraltemp_data" `
  --output outputs/looe_key_sst.csv `
  --resume
```

If the run is interrupted, use the same command again. The script processes files in sorted filename order and skips any `source_file` values already present in `outputs/looe_key_sst.csv`.

Before starting a long Windows run from an external drive:

- Plug the computer into power.
- Turn off sleep while plugged in.
- Make sure the external drive will not sleep or disconnect.
- Keep the PowerShell window open until the command finishes.
- Keep the output files on the computer's internal drive if the external drive is slow or unreliable.

To save terminal output to a log file in PowerShell:

```powershell
Rscript scripts/R/extract_looe_key_sst.R `
  --input "E:/coraltemp_data" `
  --output outputs/looe_key_sst.csv `
  --resume *> outputs/run_log.txt
```

On Linux, `nohup` can keep the command running after closing the terminal:

```bash
nohup Rscript scripts/R/extract_looe_key_sst.R \
  --input /media/name/coraltemp_data \
  --output outputs/looe_key_sst.csv \
  --resume \
  > outputs/run_log.txt 2>&1 &
```

On macOS, `caffeinate` can prevent sleep while the command runs:

```bash
caffeinate -dims Rscript scripts/R/extract_looe_key_sst.R \
  --input /Volumes/coraltemp_drive/coraltemp_data \
  --output outputs/looe_key_sst.csv \
  --resume
```

## Chunked processing

Chunked processing is useful when the dataset is very large or when the files are already organized by year, month, or drive folder.

The simplest chunking method is to process one folder at a time and use the same output files with `--resume`:

```powershell
Rscript scripts/R/extract_looe_key_sst.R --input "E:/coraltemp/1985" --output outputs/looe_key_sst.csv --resume
Rscript scripts/R/extract_looe_key_sst.R --input "E:/coraltemp/1986" --output outputs/looe_key_sst.csv --resume
Rscript scripts/R/extract_looe_key_sst.R --input "E:/coraltemp/1987" --output outputs/looe_key_sst.csv --resume
```

If all files are in one large folder, use sorted file ranges. The script sorts filenames first, then applies the range. Indexes are 1-based.

```powershell
Rscript scripts/R/extract_looe_key_sst.R --input "E:/coraltemp_data" --output outputs/looe_key_sst.csv --resume --start-index 1 --end-index 5000
Rscript scripts/R/extract_looe_key_sst.R --input "E:/coraltemp_data" --output outputs/looe_key_sst.csv --resume --start-index 5001 --end-index 10000
Rscript scripts/R/extract_looe_key_sst.R --input "E:/coraltemp_data" --output outputs/looe_key_sst.csv --resume --start-index 10001 --end-index 15000
```

You can rerun any chunk with `--resume`. Already processed files in that chunk are skipped.

When chunking by folder, make sure the NetCDF filenames are unique across those folders if all chunks write to the same output CSV.

## Options

| Option | Required | When to use it |
|---|---:|---|
| `NETCDF_OR_DIR` | one input required | First argument after the script name. Use one NetCDF file or a folder of `.nc` / `.nc4` files. Not needed if you use `--input` or `CORALTEMP_DATA_DIR`. |
| `-i`, `--input` | one input required | Clearer alternative to `NETCDF_OR_DIR`. Recommended when the data folder path is long or contains spaces. |
| `-o`, `--output` | yes | Sets the summary CSV path. |
| `--cells-output` | no | Sets the cell-level CSV path. If omitted, the script adds `_cells` to the summary CSV name. |
| `--report` | no | Sets the Markdown report path. If omitted, the script adds `_report.md` to the summary CSV name. |
| `--append` | no | Adds rows to existing CSV files instead of overwriting them. Use carefully to avoid duplicate rows. |
| `--resume` | no | Skips files already listed in the existing summary CSV and appends only missing files. Recommended for long runs. |
| `--start-index` | no | Processes from this sorted file index, using 1-based indexing. Useful for chunks. |
| `--end-index` | no | Processes through this sorted file index, using 1-based indexing. Useful for chunks. |
| `--lat` | no | Changes the target latitude. Default: `24.5453`. |
| `--lon` | no | Changes the target longitude. Default: `-81.4054`. |
| `--radius-deg` | no | Changes the extraction radius in degrees. Default: `0.05`. |

## Example with explicit output paths

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test \
  --output outputs/looe_key_sst_1985.csv \
  --cells-output outputs/looe_key_sst_1985_cells.csv \
  --report outputs/looe_key_sst_1985_report.md
```

## Example using append mode

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_more_files \
  --output outputs/looe_key_sst.csv \
  --cells-output outputs/looe_key_sst_cells.csv \
  --report outputs/looe_key_sst_latest_run_report.md \
  --append
```

Use this only if `outputs/looe_key_sst.csv` and `outputs/looe_key_sst_cells.csv` already contain results you want to keep.

For interrupted runs, prefer `--resume` because it checks the existing summary CSV before adding rows.

## Interpreting the report

The report includes:

- Number of files found.
- Number of files processed successfully.
- Number of files skipped.
- Names of skipped files and the error message for each one.
- Date range of successfully processed files.
- Total selected and valid grid-cell rows.

If any files are skipped, the script still writes successful results, but exits with a nonzero status so the issue is visible.
