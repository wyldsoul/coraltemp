#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)

if (any(args %in% c("-h", "--help"))) {
  cat(
    paste(
      "Usage:",
      "  Rscript scripts/R/map.R [--cells PATH] [--output PATH]",
      "",
      "Create a Leaflet HTML map from the Looe Key cell-level SST CSV.",
      "",
      "Defaults:",
      "  --cells outputs/looe_key_sst_1985_cells.csv",
      "  --output outputs/looe_key_sst_map.html",
      sep = "\n"
    )
  )
  quit(status = 0)
}

required_packages <- c("leaflet", "htmlwidgets")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  stop(
    "Missing required R package(s): ",
    paste(missing_packages, collapse = ", "),
    ". Install with: install.packages(c(",
    paste(sprintf('"%s"', missing_packages), collapse = ", "),
    "))",
    call. = FALSE
  )
}

cells_path <- file.path("outputs", "looe_key_sst_1985_cells.csv")
output_path <- file.path("outputs", "looe_key_sst_map.html")

i <- 1
while (i <= length(args)) {
  if (args[i] == "--cells") {
    cells_path <- args[i + 1]
    i <- i + 2
  } else if (args[i] == "--output") {
    output_path <- args[i + 1]
    i <- i + 2
  } else {
    stop("Unknown argument: ", args[i], call. = FALSE)
  }
}

if (!file.exists(cells_path)) {
  stop("Cell-level CSV does not exist: ", cells_path, call. = FALSE)
}

output_dir <- dirname(output_path)
if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
}

cells <- read.csv(cells_path, stringsAsFactors = FALSE)

required_columns <- c(
  "target_lat",
  "target_lon",
  "grid_lat",
  "grid_lon",
  "sst_c",
  "valid"
)
missing_columns <- setdiff(required_columns, names(cells))

if (length(missing_columns) > 0) {
  stop(
    "Cell-level CSV is missing required column(s): ",
    paste(missing_columns, collapse = ", "),
    call. = FALSE
  )
}

looe_key_lat <- cells$target_lat[1]
looe_key_lon <- cells$target_lon[1]

map <- leaflet::leaflet(cells)
map <- leaflet::addProviderTiles(
  map,
  leaflet::providers$Esri.WorldImagery,
  group = "Satellite"
)
map <- leaflet::addProviderTiles(
  map,
  leaflet::providers$OpenStreetMap,
  group = "OpenStreetMap"
)
map <- leaflet::addCircleMarkers(
  map,
  lng = ~grid_lon,
  lat = ~grid_lat,
  radius = 6,
  stroke = TRUE,
  weight = 2,
  fillOpacity = 0.8,
  popup = ~paste0(
    "<b>Grid Cell</b><br>",
    "Lat: ", grid_lat, "<br>",
    "Lon: ", grid_lon, "<br>",
    "SST: ", round(sst_c, 2), " deg C<br>",
    "Valid: ", valid
  ),
  group = "SST Grid Cells"
)
map <- leaflet::addMarkers(
  map,
  lng = looe_key_lon,
  lat = looe_key_lat,
  popup = "Looe Key Target",
  group = "Looe Key"
)
map <- leaflet::addLayersControl(
  map,
  baseGroups = c("Satellite", "OpenStreetMap"),
  overlayGroups = c("SST Grid Cells", "Looe Key"),
  options = leaflet::layersControlOptions(collapsed = FALSE)
)
map <- leaflet::setView(
  map,
  lng = looe_key_lon,
  lat = looe_key_lat,
  zoom = 11
)

tryCatch(
  htmlwidgets::saveWidget(map, output_path, selfcontained = TRUE),
  error = function(e) {
    warning(
      "Could not save a self-contained HTML file. Saving with supporting files instead: ",
      conditionMessage(e),
      call. = FALSE
    )
    htmlwidgets::saveWidget(map, output_path, selfcontained = FALSE)
  }
)

cat("Wrote map to ", output_path, "\n", sep = "")
