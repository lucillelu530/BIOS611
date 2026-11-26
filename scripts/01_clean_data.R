# 01_clean_data.R
# Turn the raw LTER export into a tidy analysis table.
# Input : data/raw/penguins_raw.csv
# Output: data/derived/penguins_clean.csv
#         results/data_summary.csv   (per-species summary used in the report)
#         results/missingness.csv    (missing values per variable)

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(tidyr)
})

dir.create("data/derived", recursive = TRUE, showWarnings = FALSE)
dir.create("results", recursive = TRUE, showWarnings = FALSE)

raw <- read_csv("data/raw/penguins_raw.csv", show_col_types = FALSE)

clean <- raw %>%
  transmute(
    sample_id     = `Individual ID`,
    study         = studyName,
    species       = sub(" .*", "", Species),          # "Adelie", "Chinstrap", "Gentoo"
    island        = Island,
    year          = as.integer(format(as.Date(`Date Egg`), "%Y")),
    clutch_done   = `Clutch Completion` == "Yes",
    bill_length_mm  = `Culmen Length (mm)`,
    bill_depth_mm   = `Culmen Depth (mm)`,
    flipper_length_mm = `Flipper Length (mm)`,
    body_mass_g   = `Body Mass (g)`,
    sex           = case_when(Sex == "MALE" ~ "male",
                              Sex == "FEMALE" ~ "female",
                              TRUE ~ NA_character_),
    delta15N      = `Delta 15 N (o/oo)`,
    delta13C      = `Delta 13 C (o/oo)`
  ) %>%
  mutate(species = factor(species, levels = c("Adelie", "Chinstrap", "Gentoo")),
         island  = factor(island),
         sex     = factor(sex, levels = c("female", "male")))

# Missingness is reported on the full table, before any rows are dropped.
missing_tbl <- clean %>%
  summarise(across(everything(), ~ sum(is.na(.x)))) %>%
  pivot_longer(everything(), names_to = "variable", values_to = "n_missing") %>%
  mutate(n_total = nrow(clean))
write_csv(missing_tbl, "results/missingness.csv")

# Two birds have no body measurements at all; drop them.
clean <- clean %>%
  filter(!is.na(bill_length_mm), !is.na(bill_depth_mm),
         !is.na(flipper_length_mm), !is.na(body_mass_g))

write_csv(clean, "data/derived/penguins_clean.csv")

summary_tbl <- clean %>%
  group_by(species) %>%
  summarise(
    n            = n(),
    islands      = paste(sort(unique(as.character(island))), collapse = ", "),
    bill_length  = sprintf("%.1f (%.1f)", mean(bill_length_mm), sd(bill_length_mm)),
    bill_depth   = sprintf("%.1f (%.1f)", mean(bill_depth_mm), sd(bill_depth_mm)),
    flipper      = sprintf("%.0f (%.0f)", mean(flipper_length_mm), sd(flipper_length_mm)),
    body_mass    = sprintf("%.0f (%.0f)", mean(body_mass_g), sd(body_mass_g)),
    pct_female   = sprintf("%.0f%%", 100 * mean(sex == "female", na.rm = TRUE)),
    .groups = "drop"
  )
write_csv(summary_tbl, "results/data_summary.csv")

message("Clean data: ", nrow(clean), " penguins, ", ncol(clean), " variables")
