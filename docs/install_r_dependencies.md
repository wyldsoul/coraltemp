# Installing R Dependencies

This project uses the R script `scripts/R/extract_looe_key_sst.R` to read CoralTemp NetCDF files and extract sea-surface temperature near Looe Key.

The script needs:

- R
- The R package `terra`

`terra` is the only R package required by the extraction script. It reads the NetCDF files and extracts values from the sea-surface temperature raster.

The optional map script `scripts/R/map.R` also needs:

- `leaflet`
- `htmlwidgets`

## Check Whether R Is Installed

Open Terminal, Command Prompt, or PowerShell and run:

```bash
Rscript --version
```

If R is installed, this prints an R version number. If the command is not found, install R first.

## macOS

### 1. Install R

Download and install R from:

```text
https://cran.r-project.org/bin/macosx/
```

Choose the current recommended R installer for macOS.

### 2. Install `terra`

Open the R app or run `R` from Terminal, then run:

```r
install.packages("terra")
```

### 3. Test the install

From Terminal, run:

```bash
Rscript -e 'library(terra); packageVersion("terra")'
```

If this prints a version number, `terra` is installed.

## Windows

### 1. Install R

Download and install R from:

```text
https://cran.r-project.org/bin/windows/base/
```

Use the default installer options.

### 2. Install Rtools if needed

Most Windows users can install `terra` from a prebuilt binary and do not need Rtools.

If R asks to compile packages from source, install Rtools from:

```text
https://cran.r-project.org/bin/windows/Rtools/
```

After installing Rtools, restart R or RStudio.

### 3. Install `terra`

Open R or RStudio and run:

```r
install.packages("terra")
```

### 4. Test the install

Open Command Prompt or PowerShell and run:

```powershell
Rscript -e "library(terra); packageVersion('terra')"
```

If this prints a version number, `terra` is installed.

## Linux

Linux setup depends on the distribution. The `terra` package may need system geospatial libraries before it can install from R.

### Ubuntu or Debian

Install R and common geospatial build dependencies:

```bash
sudo apt update
sudo apt install r-base r-base-dev libgdal-dev libproj-dev libgeos-dev libudunits2-dev libnetcdf-dev
```

Then install `terra` from R:

```bash
Rscript -e 'install.packages("terra", repos = "https://cloud.r-project.org")'
```

Test the install:

```bash
Rscript -e 'library(terra); packageVersion("terra")'
```

### Fedora

Install R and common geospatial build dependencies:

```bash
sudo dnf install R gdal-devel proj-devel geos-devel udunits2-devel netcdf-devel
```

Then install `terra` from R:

```bash
Rscript -e 'install.packages("terra", repos = "https://cloud.r-project.org")'
```

Test the install:

```bash
Rscript -e 'library(terra); packageVersion("terra")'
```

## Run the Extractor After Installing

From the project folder, run:

```bash
Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv
```

If the NetCDF files are in a different folder, use `--input`:

```bash
Rscript scripts/R/extract_looe_key_sst.R --input "path/to/coraltemp_data" -o outputs/looe_key_sst.csv
```

On Windows PowerShell, a path can look like this:

```powershell
Rscript scripts/R/extract_looe_key_sst.R --input "C:/Users/name/Documents/coraltemp_data" -o outputs/looe_key_sst.csv
```

This writes:

- `outputs/looe_key_sst_1985.csv`
- `outputs/looe_key_sst_1985_cells.csv`
- `outputs/looe_key_sst_1985_report.md`

## Optional Map Dependencies

To create the Leaflet HTML map, install:

```r
install.packages(c("leaflet", "htmlwidgets"))
```

Then run:

```bash
Rscript scripts/R/map.R
```

This reads `outputs/looe_key_sst_1985_cells.csv` and writes `outputs/looe_key_sst_map.html`.

## Troubleshooting

If `Rscript --version` fails, R is not installed or is not available on the system path.

If `library(terra)` fails, install `terra` again with:

```r
install.packages("terra")
```

On Linux, if installing `terra` fails, check that the GDAL, PROJ, GEOS, UDUNITS2, and NetCDF development libraries are installed.

On Windows, if R asks to compile packages from source and the install fails, install Rtools and try again.
