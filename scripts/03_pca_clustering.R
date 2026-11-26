# 03_pca_clustering.R
# Course methods: principal component analysis + k-means clustering.
#  Q4: Is there low-dimensional structure in the four body measurements,
#      and does it line up with species?           -> figures/fig4_pca.png
#  Q5: If we did not know species, how many groups would an unsupervised
#      method find, and do they match species?     -> figures/fig5_kmeans.png
# Results: results/pca_variance.csv, results/pca_loadings.csv,
#          results/kmeans_selection.csv, results/kmeans_vs_species.csv,
#          results/kmeans_ari.csv

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(cluster)
  library(patchwork)
})

source("scripts/utils.R")
set.seed(611)

peng <- read_clean()
X <- scale(as.matrix(peng[, morph_vars]))   # standardise: units differ (mm vs g)

# ---- PCA --------------------------------------------------------------------
pca <- prcomp(X)
var_tbl <- tibble(
  component = paste0("PC", seq_along(pca$sdev)),
  variance  = pca$sdev^2,
  prop      = variance / sum(variance),
  cum_prop  = cumsum(prop)
)
write_csv(var_tbl, "results/pca_variance.csv")

loadings <- as_tibble(pca$rotation, rownames = "variable")
write_csv(loadings, "results/pca_loadings.csv")

scores <- as_tibble(pca$x[, 1:2]) %>% bind_cols(peng %>% select(species, sex))

arrow_scale <- 2.5
arrows <- loadings %>% mutate(PC1 = PC1 * arrow_scale, PC2 = PC2 * arrow_scale,
                              label = sub("_(mm|g)$", "", variable),
                              # flipper and mass arrows nearly coincide: spread labels
                              nudge_y = case_when(variable == "flipper_length_mm" ~ 0.25,
                                                  variable == "body_mass_g" ~ -0.25,
                                                  TRUE ~ 0))

p4 <- ggplot(scores, aes(PC1, PC2)) +
  geom_point(aes(colour = species), alpha = 0.7, size = 1.8) +
  geom_segment(data = arrows, aes(x = 0, y = 0, xend = PC1, yend = PC2),
               arrow = arrow(length = unit(0.2, "cm")), colour = "grey20") +
  geom_label(data = arrows, aes(PC1 * 1.15, PC2 * 1.15 + nudge_y, label = label),
             size = 3, label.size = 0, fill = alpha("white", 0.7)) +
  scale_colour_manual(values = species_colours) +
  labs(x = sprintf("PC1 (%.0f%% of variance)", 100 * var_tbl$prop[1]),
       y = sprintf("PC2 (%.0f%% of variance)", 100 * var_tbl$prop[2]),
       colour = "Species", title = "PCA of standardised body measurements") +
  coord_equal() +
  theme_project()
ggsave("figures/fig4_pca.png", p4, width = 7, height = 5, dpi = 200)

# ---- k-means: choose k ------------------------------------------------------
D <- dist(X)
sel <- lapply(1:8, function(k) {
  km <- kmeans(X, centers = k, nstart = 50)
  sil <- if (k > 1) mean(silhouette(km$cluster, D)[, "sil_width"]) else NA_real_
  tibble(k = k, tot_withinss = km$tot.withinss, mean_silhouette = sil)
}) %>% bind_rows()
write_csv(sel, "results/kmeans_selection.csv")

best_k <- sel$k[which.max(sel$mean_silhouette)]

# Fit k = 3 (the number of species) for the comparison with true labels.
km3 <- kmeans(X, centers = 3, nstart = 50)
peng$cluster <- factor(km3$cluster)

xtab <- peng %>% count(cluster, species) %>%
  pivot_wider(names_from = species, values_from = n, values_fill = 0)
write_csv(xtab, "results/kmeans_vs_species.csv")

ari_tbl <- tibble(
  k_silhouette_best = best_k,
  ari_k3_species    = adjusted_rand(peng$cluster, peng$species),
  ari_k3_species_sex = adjusted_rand(peng$cluster,
                                     interaction(peng$species, peng$sex))
)
write_csv(ari_tbl, "results/kmeans_ari.csv")

# ---- Figure 5: model selection + clusters in PCA space ----------------------
p5a <- ggplot(sel, aes(k, tot_withinss)) +
  geom_line() + geom_point() +
  scale_x_continuous(breaks = 1:8) +
  labs(x = "Number of clusters k", y = "Total within-cluster SS",
       title = "Elbow plot") +
  theme_project()

p5b <- ggplot(filter(sel, k > 1), aes(k, mean_silhouette)) +
  geom_line() + geom_point() +
  geom_point(data = filter(sel, k == best_k), colour = "red", size = 3) +
  scale_x_continuous(breaks = 2:8) +
  labs(x = "Number of clusters k", y = "Mean silhouette width",
       title = "Silhouette") +
  theme_project()

p5c <- scores %>% mutate(cluster = peng$cluster) %>%
  ggplot(aes(PC1, PC2, colour = cluster, shape = species)) +
  geom_point(alpha = 0.8, size = 1.8) +
  scale_colour_brewer(palette = "Set1") +
  labs(colour = "k-means\ncluster", shape = "Species",
       title = "k = 3 clusters vs. true species") +
  coord_equal() +
  theme_project()

p5 <- (p5a | p5b) / p5c + plot_layout(heights = c(1, 1.6))
ggsave("figures/fig5_kmeans.png", p5, width = 8, height = 8, dpi = 200)

message("PCA and clustering done. Best k by silhouette = ", best_k)
