#!/usr/bin/env Rscript

# Read command-line arguments supplied after the script name.
args <- commandArgs(trailingOnly = TRUE)

# Print a short usage message when no NetCDF file is supplied or help is requested.
if (length(args) < 1 || any(args %in% c("-h", "--help"))) {
  cat(
    paste(
      "Usage:",
      "  Rscript scripts/R/extract_looe_key_sst.R NETCDF_OR_DIR -o OUTPUT [--cells-output PATH] [--report PATH]",
      "                                                   [--append] [--resume] [--start-index N] [--end-index N]",
      "                                                   [--lat LAT] [--lon LON] [--radius-deg RADIUS]",
      "",
      "  Rscript scripts/R/extract_looe_key_sst.R --input NETCDF_OR_DIR -o OUTPUT [--cells-output PATH] [--report PATH]",
      "                                                   [--append] [--resume] [--start-index N] [--end-index N]",
      "                                                   [--lat LAT] [--lon LON] [--radius-deg RADIUS]",
      "",
      "Extract all CoralTemp grid cells within a radius of the Looe Key target point.",
      "When NETCDF_OR_DIR is a directory, all .nc/.nc4 files are processed in sorted order",
      "and rows are written to the summary CSV and cell-level CSV.",
      "",
      "Input can be supplied as the first argument, with --input, or with the CORALTEMP_DATA_DIR environment variable.",
      "",
      "By default, existing output files are overwritten. Use --resume to skip files already listed in the summary CSV.",
      "Use --start-index and --end-index to process a sorted subset of a large folder.",
      sep = "\n"
    )
  )
  quit(status = 0)
}

if (!requireNamespace("terra", quietly = TRUE)) {
  stop(
    "The R package 'terra' is required. Install it in R with: install.packages('terra')",
    call. = FALSE
  )
}

suppressPackageStartupMessages(library(terra))

# These are filled from the command line below.
# Users normally provide input_path with --input or as the first argument:
#   Rscript scripts/R/extract_looe_key_sst.R --input "path/to/nc/files" -o outputs/looe_key_sst.csv
input_path <- NA_character_

# Users provide output_path with -o or --output. This is the summary CSV path.
output_path <- NA_character_
target_lat <- 24.5453
target_lon <- -81.4054
radius_deg <- 0.05
cells_output_path <- NA_character_
report_path <- NA_character_
append_mode <- FALSE
resume_mode <- FALSE
start_index <- NA_integer_
end_index <- NA_integer_

# Parse optional arguments in a simple linear loop.
i <- 1
while (i <= length(args)) {
  if (args[i] %in% c("-i", "--input")) {
    input_path <- args[i + 1]
    i <- i + 2
  } else if (args[i] %in% c("-o", "--output")) {
    output_path <- args[i + 1]
    i <- i + 2
  } else if (args[i] == "--lat") {
    target_lat <- as.numeric(args[i + 1])
    i <- i + 2
  } else if (args[i] == "--lon") {
    target_lon <- as.numeric(args[i + 1])
    i <- i + 2
  } else if (args[i] == "--radius-deg") {
    radius_deg <- as.numeric(args[i + 1])
    i <- i + 2
  } else if (args[i] == "--cells-output") {
    cells_output_path <- args[i + 1]
    i <- i + 2
  } else if (args[i] == "--report") {
    report_path <- args[i + 1]
    i <- i + 2
  } else if (args[i] == "--append") {
    append_mode <- TRUE
    i <- i + 1
  } else if (args[i] == "--resume") {
    resume_mode <- TRUE
    append_mode <- TRUE
    i <- i + 1
  } else if (args[i] == "--start-index") {
    start_index <- as.integer(args[i + 1])
    i <- i + 2
  } else if (args[i] == "--end-index") {
    end_index <- as.integer(args[i + 1])
    i <- i + 2
  } else if (!startsWith(args[i], "-") && is.na(input_path)) {
    input_path <- args[i]
    i <- i + 1
  } else {
    stop("Unknown argument: ", args[i], call. = FALSE)
  }
}

if (is.na(input_path)) {
  env_input_path <- Sys.getenv("CORALTEMP_DATA_DIR", unset = NA_character_)
  if (!is.na(env_input_path) && nzchar(env_input_path)) {
    input_path <- env_input_path
  }
}

if (is.na(input_path)) {
  stop(
    "Missing input path. Provide NETCDF_OR_DIR as the first argument, use --input PATH, or set CORALTEMP_DATA_DIR.",
    call. = FALSE
  )
}

# The summary CSV path is required because it controls the default cell CSV path.
if (is.na(output_path)) {
  stop("Missing required -o/--output argument", call. = FALSE)
}

# If the cell-level output path was not given, derive it from the summary path.
if (is.na(cells_output_path)) {
  output_ext <- tools::file_ext(output_path)
  output_stem <- sub(paste0("\\.", output_ext, "$"), "", output_path)
  cells_output_path <- paste0(output_stem, "_cells.", output_ext)
}

if (is.na(report_path)) {
  output_ext <- tools::file_ext(output_path)
  output_stem <- sub(paste0("\\.", output_ext, "$"), "", output_path)
  report_path <- paste0(output_stem, "_report.md")
}

if (!file.exists(input_path)) {
  stop("Input path does not exist: ", input_path, call. = FALSE)
}

if (dir.exists(input_path)) {
  netcdf_paths <- list.files(
    input_path,
    pattern = "\\.nc4?$",
    full.names = TRUE
  )
  netcdf_paths <- sort(netcdf_paths)
} else {
  netcdf_paths <- input_path
}

if (length(netcdf_paths) == 0) {
  stop("No .nc or .nc4 files found in: ", input_path, call. = FALSE)
}

total_input_count <- length(netcdf_paths)

if (!is.na(start_index) || !is.na(end_index)) {
  if (is.na(start_index)) {
    start_index <- 1L
  }
  if (is.na(end_index)) {
    end_index <- total_input_count
  }
  if (is.na(start_index) || is.na(end_index) || start_index < 1 || end_index < start_index) {
    stop("--start-index and --end-index must define a valid 1-based file range", call. = FALSE)
  }
  if (start_index > total_input_count) {
    stop("--start-index is greater than the number of files found: ", total_input_count, call. = FALSE)
  }
  end_index <- min(end_index, total_input_count)
  netcdf_paths <- netcdf_paths[start_index:end_index]
}

ensure_parent_dir <- function(path) {
  parent_dir <- dirname(path)
  if (!dir.exists(parent_dir)) {
    dir.create(parent_dir, recursive = TRUE, showWarnings = FALSE)
  }
}

ensure_parent_dir(output_path)
ensure_parent_dir(cells_output_path)
ensure_parent_dir(report_path)

if (resume_mode && file.exists(output_path) && !file.exists(cells_output_path)) {
  stop(
    "--resume found an existing summary CSV but no cell-level CSV at: ",
    cells_output_path,
    ". Restore the cell CSV or choose a new output path.",
    call. = FALSE
  )
}

if (!append_mode) {
  existing_outputs <- c(output_path, cells_output_path, report_path)
  existing_outputs <- existing_outputs[file.exists(existing_outputs)]
  if (length(existing_outputs) > 0) {
    invisible(file.remove(existing_outputs))
  }
}

append_csv <- function(rows, path) {
  write.table(
    rows,
    file = path,
    sep = ",",
    row.names = FALSE,
    col.names = !file.exists(path),
    append = file.exists(path),
    na = "",
    qmethod = "double"
  )
}

read_processed_source_files <- function(path) {
  if (!file.exists(path)) {
    return(character())
  }

  existing_rows <- read.csv(path, stringsAsFactors = FALSE)
  if (!("source_file" %in% names(existing_rows))) {
    stop(
      "--resume requires the existing summary CSV to contain a source_file column: ",
      path,
      call. = FALSE
    )
  }

  unique(existing_rows$source_file[!is.na(existing_rows$source_file) & nzchar(existing_rows$source_file)])
}

markdown_value <- function(value) {
  value <- as.character(value)
  gsub("\\|", "\\\\|", value)
}

write_report <- function(
  path,
  started_at,
  finished_at,
  input_path,
  netcdf_paths,
  summary_rows,
  failed_rows,
  output_path,
  cells_output_path,
  append_mode,
  resume_mode,
  total_input_count,
  skipped_existing_count,
  start_index,
  end_index,
  target_lat,
  target_lon,
  radius_deg
) {
  summary_table <- if (length(summary_rows) > 0) {
    do.call(rbind, summary_rows)
  } else {
    data.frame()
  }

  processed_count <- nrow(summary_table)
  failed_count <- nrow(failed_rows)
  selected_count <- length(netcdf_paths)
  attempted_count <- selected_count - skipped_existing_count
  date_values <- if (processed_count > 0) as.Date(summary_table$date) else as.Date(character())
  valid_counts <- if (processed_count > 0) summary_table$valid_grid_cell_count else numeric()
  mean_values <- if (processed_count > 0) summary_table$mean_sst_c else numeric()

  lines <- c(
    "# Looe Key SST Extraction Report",
    "",
    "## What this script does",
    "",
    "This script reads CoralTemp NetCDF files, extracts the `analysed_sst` sea-surface temperature layer near the Looe Key target point, and writes two CSV files. The summary CSV contains one row per NetCDF file. The cell CSV contains one row per selected grid cell per file.",
    "",
    "The script can run on one NetCDF file or on a folder containing many `.nc` or `.nc4` files. Folder inputs are processed in sorted filename order.",
    "",
    "## How to run it",
    "",
    "```bash",
    "Rscript scripts/R/extract_looe_key_sst.R data/coraltemp_1985_test -o outputs/looe_key_sst_1985.csv",
    "```",
    "",
    "For a custom data folder, use `--input` and put the path in quotes if it contains spaces.",
    "",
    "```bash",
    "Rscript scripts/R/extract_looe_key_sst.R --input \"path/to/coraltemp/files\" -o outputs/looe_key_sst.csv",
    "```",
    "",
    "## Options",
    "",
    "| Option | Required | Description |",
    "|---|---:|---|",
    "| `NETCDF_OR_DIR` | one input required | The first argument. Use either one NetCDF file or a folder containing `.nc` / `.nc4` files. Not needed if you use `--input` or `CORALTEMP_DATA_DIR`. |",
    "| `-i`, `--input` | one input required | Alternative to the first argument. This is useful when the data folder path is long or contains spaces. |",
    "| `-o`, `--output` | yes | Path for the summary CSV. This has one row per successfully processed file. |",
    "| `--cells-output` | no | Path for the cell-level CSV. If omitted, the script adds `_cells` to the summary CSV name. |",
    "| `--report` | no | Path for this Markdown report. If omitted, the script adds `_report.md` to the summary CSV name. |",
    "| `--append` | no | Add new rows to existing CSV files. Without this option, existing output files are overwritten to avoid accidental duplicate rows. |",
    "| `--resume` | no | Skip files already listed in the existing summary CSV and append only missing files. Use this after an interrupted long run. |",
    "| `--start-index` | no | First sorted input file to process, using 1-based indexing. Useful for chunked processing. |",
    "| `--end-index` | no | Last sorted input file to process, using 1-based indexing. Useful for chunked processing. |",
    "| `--lat` | no | Target latitude. Default is `24.5453`. |",
    "| `--lon` | no | Target longitude. Default is `-81.4054`. |",
    "| `--radius-deg` | no | Radius around the target point, in degrees. Default is `0.05`. |",
    "",
    "## Run settings",
    "",
    paste0("- Started: ", format(started_at, "%Y-%m-%d %H:%M:%S %Z")),
    paste0("- Finished: ", format(finished_at, "%Y-%m-%d %H:%M:%S %Z")),
    paste0("- Input path: `", input_path, "`"),
    paste0("- Summary CSV: `", output_path, "`"),
    paste0("- Cell CSV: `", cells_output_path, "`"),
    paste0("- Report: `", path, "`"),
    paste0("- Output mode: ", ifelse(resume_mode, "resume", ifelse(append_mode, "append", "overwrite"))),
    paste0("- Report scope: this report describes only this script run", ifelse(append_mode, "; existing CSV rows from earlier runs are not included in these counts.", ".")),
    paste0("- Total input files found: ", total_input_count),
    paste0("- Selected file range: ", ifelse(is.na(start_index) && is.na(end_index), "all files", paste0(start_index, " to ", end_index))),
    paste0("- Target latitude: ", target_lat),
    paste0("- Target longitude: ", target_lon),
    paste0("- Radius degrees: ", radius_deg),
    "",
    "## Result summary",
    "",
    paste0("- Files selected for this run: ", selected_count),
    paste0("- Files skipped because they were already in the summary CSV: ", skipped_existing_count),
    paste0("- Files attempted in this run: ", attempted_count),
    paste0("- Files processed successfully in this run: ", processed_count),
    paste0("- Files skipped: ", failed_count),
    paste0("- Total selected cell rows: ", if (processed_count > 0) sum(summary_table$grid_cell_count) else 0),
    paste0("- Total valid cell rows: ", if (processed_count > 0) sum(summary_table$valid_grid_cell_count) else 0),
    paste0("- Date range: ", if (length(date_values) > 0) paste(min(date_values), "to", max(date_values)) else "none"),
    paste0("- Files with zero valid SST cells: ", if (length(valid_counts) > 0) sum(valid_counts == 0) else 0),
    paste0("- Mean SST range: ", if (length(mean_values) > 0 && any(!is.na(mean_values))) paste0(round(min(mean_values, na.rm = TRUE), 4), " to ", round(max(mean_values, na.rm = TRUE), 4), " C") else "none"),
    "",
    "## Skipped files",
    ""
  )

  if (failed_count > 0) {
    lines <- c(lines, "| File | Reason |", "|---|---|")
    for (row_index in seq_len(failed_count)) {
      lines <- c(
        lines,
        paste0(
          "| `",
          markdown_value(failed_rows$file[row_index]),
          "` | ",
          markdown_value(failed_rows$reason[row_index]),
          " |"
        )
      )
    }
  } else {
    lines <- c(lines, "No files were skipped.")
  }

  writeLines(lines, path)
}

extract_file <- function(netcdf_path) {
  # Open only the CoralTemp SST layer. terra applies the NetCDF scale factor, so
  # values are read directly as degrees Celsius.
  sst <- rast(netcdf_path)[["analysed_sst"]]

  # Build vectors of grid-center longitudes and latitudes from raster columns/rows.
  lon_values <- xFromCol(sst, seq_len(ncol(sst)))
  lat_values <- sort(yFromRow(sst, seq_len(nrow(sst))))

  # First reduce the search to the small lat/lon window around the target point.
  lat_candidates <- lat_values[abs(lat_values - target_lat) <= radius_deg]
  lon_candidates <- lon_values[abs(lon_values - target_lon) <= radius_deg]

  # Create candidate grid-center coordinate pairs from that small window.
  candidate_points <- expand.grid(
    grid_lat = lat_candidates,
    grid_lon = lon_candidates,
    KEEP.OUT.ATTRS = FALSE
  )

  # Compute simple Euclidean distance in degrees and keep points inside the radius.
  candidate_points$distance_deg <- sqrt(
    (candidate_points$grid_lat - target_lat)^2 +
      (candidate_points$grid_lon - target_lon)^2
  )

  cell_rows <- candidate_points[candidate_points$distance_deg <= radius_deg, ]
  cell_rows <- cell_rows[order(cell_rows$grid_lat, cell_rows$grid_lon), ]
  source_file <- basename(netcdf_path)
  scene_date <- as.character(as.Date(time(sst)[1]))

  if (nrow(cell_rows) > 0) {
    # Extract SST only at the selected grid centers instead of loading the full grid.
    xy <- as.matrix(cell_rows[, c("grid_lon", "grid_lat")])
    sst_values <- terra::extract(sst, xy)[, 1]

    # Assemble the cell-level output table.
    cell_rows <- data.frame(
      date = scene_date,
      target_lat = target_lat,
      target_lon = target_lon,
      radius_deg = radius_deg,
      grid_lat = cell_rows$grid_lat,
      grid_lon = cell_rows$grid_lon,
      lat_index = round((cell_rows$grid_lat - min(lat_values)) / res(sst)[2]),
      lon_index = round((cell_rows$grid_lon - min(lon_values)) / res(sst)[1]),
      sst_c = sst_values,
      raw_sst = round(sst_values / 0.01),
      valid = !is.na(sst_values),
      source_file = source_file
    )
  } else {
    # Preserve the expected CSV columns even when no cells are selected.
    cell_rows <- data.frame(
      date = character(),
      target_lat = numeric(),
      target_lon = numeric(),
      radius_deg = numeric(),
      grid_lat = numeric(),
      grid_lon = numeric(),
      lat_index = integer(),
      lon_index = integer(),
      sst_c = numeric(),
      raw_sst = integer(),
      valid = logical(),
      source_file = character()
    )
  }

  # Use only valid SST values for the daily/scene summary.
  valid_sst <- cell_rows$sst_c[cell_rows$valid]

  # Build the one-row summary table.
  summary_row <- data.frame(
    date = scene_date,
    target_lat = target_lat,
    target_lon = target_lon,
    radius_deg = radius_deg,
    grid_cell_count = nrow(cell_rows),
    valid_grid_cell_count = length(valid_sst),
    mean_sst_c = if (length(valid_sst) > 0) mean(valid_sst) else NA_real_,
    min_sst_c = if (length(valid_sst) > 0) min(valid_sst) else NA_real_,
    max_sst_c = if (length(valid_sst) > 0) max(valid_sst) else NA_real_,
    min_grid_lat = if (nrow(cell_rows) > 0) min(cell_rows$grid_lat) else NA_real_,
    max_grid_lat = if (nrow(cell_rows) > 0) max(cell_rows$grid_lat) else NA_real_,
    min_grid_lon = if (nrow(cell_rows) > 0) min(cell_rows$grid_lon) else NA_real_,
    max_grid_lon = if (nrow(cell_rows) > 0) max(cell_rows$grid_lon) else NA_real_,
    source_file = source_file
  )

  list(summary_row = summary_row, cell_rows = cell_rows)
}

processed_count <- 0
summary_rows <- list()
failed_rows <- data.frame(file = character(), reason = character())
processed_source_files <- if (resume_mode) read_processed_source_files(output_path) else character()
skipped_existing_count <- 0
started_at <- Sys.time()

for (file_index in seq_along(netcdf_paths)) {
  netcdf_path <- netcdf_paths[file_index]
  source_file <- basename(netcdf_path)

  if (resume_mode && source_file %in% processed_source_files) {
    skipped_existing_count <- skipped_existing_count + 1
    if (file_index <= 5 || file_index %% 100 == 0 || file_index == length(netcdf_paths)) {
      cat(
        sprintf(
          "Checked %d/%d: %s already exists in %s; skipping\n",
          file_index,
          length(netcdf_paths),
          source_file,
          output_path
        )
      )
    }
    next
  }

  extracted <- tryCatch(
    extract_file(netcdf_path),
    error = function(e) {
      warning(
        "Skipping ",
        source_file,
        ": ",
        conditionMessage(e),
        call. = FALSE
      )
      failed_rows <<- rbind(
        failed_rows,
        data.frame(file = source_file, reason = conditionMessage(e))
      )
      NULL
    }
  )

  if (is.null(extracted)) {
    next
  }

  append_csv(extracted$summary_row, output_path)
  append_csv(extracted$cell_rows, cells_output_path)
  processed_count <- processed_count + 1
  summary_rows[[processed_count]] <- extracted$summary_row

  if (file_index <= 5 || file_index %% 100 == 0 || file_index == length(netcdf_paths)) {
    cat(
      sprintf(
        "Checked %d/%d: %s using %d valid grid cells; mean SST=%s deg C\n",
        file_index,
        length(netcdf_paths),
        source_file,
        extracted$summary_row$valid_grid_cell_count,
        ifelse(
          is.na(extracted$summary_row$mean_sst_c),
          "NA",
          as.character(extracted$summary_row$mean_sst_c)
        )
      )
    )
  }
}

finished_at <- Sys.time()
write_report(
  path = report_path,
  started_at = started_at,
  finished_at = finished_at,
  input_path = input_path,
  netcdf_paths = netcdf_paths,
  summary_rows = summary_rows,
  failed_rows = failed_rows,
  output_path = output_path,
  cells_output_path = cells_output_path,
  append_mode = append_mode,
  resume_mode = resume_mode,
  total_input_count = total_input_count,
  skipped_existing_count = skipped_existing_count,
  start_index = start_index,
  end_index = end_index,
  target_lat = target_lat,
  target_lon = target_lon,
  radius_deg = radius_deg
)

cat(
  sprintf(
    "Wrote %d file summaries to %s, cell rows to %s, and report to %s\n",
    processed_count,
    output_path,
    cells_output_path,
    report_path
  )
)

if (nrow(failed_rows) > 0) {
  warning(
    "Skipped ",
    nrow(failed_rows),
    " unreadable file(s): ",
    paste(failed_rows$file, collapse = ", "),
    call. = FALSE
  )
  quit(status = 1)
}
