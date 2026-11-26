# utils.R - small helpers shared by the analysis scripts.

species_colours <- c(Adelie = "#E07B39", Chinstrap = "#8E4FB8", Gentoo = "#2A8C8C")

morph_vars <- c("bill_length_mm", "bill_depth_mm", "flipper_length_mm", "body_mass_g")

read_clean <- function(path = "data/derived/penguins_clean.csv") {
  d <- readr::read_csv(path, show_col_types = FALSE)
  d$species <- factor(d$species, levels = c("Adelie", "Chinstrap", "Gentoo"))
  d$sex     <- factor(d$sex, levels = c("female", "male"))
  d$island  <- factor(d$island)
  d
}

theme_project <- function() {
  ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold"),
                   panel.grid.minor = ggplot2::element_blank(),
                   legend.position = "right")
}

# Adjusted Rand index between two labelings (Hubert & Arabie 1985).
adjusted_rand <- function(a, b) {
  tab <- table(a, b)
  n <- sum(tab)
  sum_comb  <- sum(choose(tab, 2))
  rows <- sum(choose(rowSums(tab), 2))
  cols <- sum(choose(colSums(tab), 2))
  expected <- rows * cols / choose(n, 2)
  max_idx  <- (rows + cols) / 2
  (sum_comb - expected) / (max_idx - expected)
}

# ROC curve points and AUC from scores and 0/1 labels (no extra packages).
roc_points <- function(score, label) {
  thr <- sort(unique(c(-Inf, score, Inf)), decreasing = TRUE)
  P <- sum(label == 1); N <- sum(label == 0)
  tpr <- sapply(thr, function(t) sum(score >= t & label == 1) / P)
  fpr <- sapply(thr, function(t) sum(score >= t & label == 0) / N)
  data.frame(threshold = thr, fpr = fpr, tpr = tpr)
}

auc_from_roc <- function(roc) {
  o <- order(roc$fpr, roc$tpr)
  x <- roc$fpr[o]; y <- roc$tpr[o]
  sum(diff(x) * (head(y, -1) + tail(y, -1)) / 2)
}
