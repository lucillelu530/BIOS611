# 02_eda_figures.R
# Exploratory figures, each answering one question about the data.
#  Q1: How are bill length and bill depth related - and does the answer
#      change once we account for species?          -> figures/fig1_bill_simpson.png
#  Q2: How does body mass differ by species and sex? -> figures/fig2_body_mass.png
#  Q3: Do the species occupy different diet niches (stable isotopes)?
#                                                    -> figures/fig3_isotopes.png
# Also writes results/bill_correlations.csv and results/isotope_anova.csv

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(ggplot2)
  library(broom)
})

source("scripts/utils.R")
dir.create("figures", showWarnings = FALSE)
dir.create("results", showWarnings = FALSE)

peng <- read_clean()

# ---- Q1: Simpson's paradox in bill shape ------------------------------------
overall <- cor.test(peng$bill_length_mm, peng$bill_depth_mm)
by_sp <- peng %>%
  group_by(species) %>%
  group_modify(~ tidy(cor.test(.x$bill_length_mm, .x$bill_depth_mm))) %>%
  ungroup()
cors <- bind_rows(
  tidy(overall) %>% mutate(species = "All species"),
  by_sp %>% mutate(species = as.character(species))
) %>%
  select(species, r = estimate, p_value = p.value, conf.low, conf.high)
write_csv(cors, "results/bill_correlations.csv")

p1 <- ggplot(peng, aes(bill_length_mm, bill_depth_mm)) +
  geom_point(aes(colour = species), alpha = 0.7, size = 1.8) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "grey30",
              linetype = "dashed", se = FALSE) +
  geom_smooth(aes(colour = species), method = "lm", formula = y ~ x, se = FALSE) +
  scale_colour_manual(values = species_colours) +
  labs(x = "Bill length (mm)", y = "Bill depth (mm)", colour = "Species",
       title = "Bill length vs. depth",
       subtitle = "Dashed: all penguins pooled. Solid: within each species.") +
  theme_project()
ggsave("figures/fig1_bill_simpson.png", p1, width = 7, height = 4.5, dpi = 200)

# ---- Q2: body mass by species and sex ---------------------------------------
p2 <- peng %>%
  filter(!is.na(sex)) %>%
  ggplot(aes(species, body_mass_g, fill = sex)) +
  geom_boxplot(outlier.shape = NA, alpha = 0.6, position = position_dodge(0.8)) +
  geom_point(position = position_jitterdodge(jitter.width = 0.15, dodge.width = 0.8),
             size = 0.9, alpha = 0.6) +
  scale_fill_manual(values = c(female = "#7B68B5", male = "#3E9C8F")) +
  labs(x = NULL, y = "Body mass (g)", fill = "Sex",
       title = "Body mass by species and sex") +
  theme_project()
ggsave("figures/fig2_body_mass.png", p2, width = 7, height = 4.5, dpi = 200)

# ---- Q3: stable isotopes (diet / foraging niche) ----------------------------
iso <- peng %>% filter(!is.na(delta15N), !is.na(delta13C))
aov15 <- tidy(aov(delta15N ~ species, data = iso)) %>% mutate(response = "delta15N")
aov13 <- tidy(aov(delta13C ~ species, data = iso)) %>% mutate(response = "delta13C")
write_csv(bind_rows(aov15, aov13) %>% filter(term == "species") %>%
            mutate(n = nrow(iso)),
          "results/isotope_anova.csv")

p3 <- ggplot(iso, aes(delta13C, delta15N, colour = species)) +
  geom_point(alpha = 0.7, size = 1.8) +
  stat_ellipse(level = 0.95, linewidth = 0.8) +
  scale_colour_manual(values = species_colours) +
  labs(x = expression(delta^13*C~"(per mil)"), y = expression(delta^15*N~"(per mil)"),
       colour = "Species", title = "Blood stable isotopes",
       subtitle = "Ellipses: 95% normal-theory contours") +
  theme_project()
ggsave("figures/fig3_isotopes.png", p3, width = 7, height = 4.5, dpi = 200)

message("EDA figures written.")
