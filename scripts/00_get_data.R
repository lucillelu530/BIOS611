# 00_get_data.R
# Download the raw Palmer Penguins data (Gorman et al. 2014, Palmer Station LTER).
# Source: https://github.com/allisonhorst/palmerpenguins (CC0 license).
# If the download fails (e.g. no internet), fall back to the copy shipped
# inside the palmerpenguins R package so the pipeline still runs.

out_file <- "data/raw/penguins_raw.csv"
dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)

url <- paste0(
  "https://raw.githubusercontent.com/allisonhorst/palmerpenguins/",
  "main/inst/extdata/penguins_raw.csv"
)

ok <- tryCatch({
  download.file(url, out_file, quiet = TRUE, mode = "wb")
  TRUE
}, error = function(e) FALSE, warning = function(w) FALSE)

if (!ok || !file.exists(out_file) || file.size(out_file) == 0) {
  message("Download failed; using the copy bundled with the palmerpenguins package.")
  file.copy(palmerpenguins::path_to_file("penguins_raw.csv"), out_file,
            overwrite = TRUE)
}

message("Wrote ", out_file, " (", length(readLines(out_file)) - 1, " rows)")
