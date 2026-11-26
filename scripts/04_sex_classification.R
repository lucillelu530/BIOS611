# 04_sex_classification.R
# Course method: logistic regression (a generalised linear model) with a
# held-out test set and 5-fold cross-validation on the training data.
#  Q6: Can we predict a penguin's sex from body measurements, and does
#      knowing the species help?                     -> figures/fig6_roc.png
# Results: results/logit_coefficients.csv, results/logit_performance.csv

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(ggplot2)
  library(broom)
})

source("scripts/utils.R")
set.seed(611)

peng <- read_clean() %>% filter(!is.na(sex)) %>%
  mutate(male = as.integer(sex == "male"))

# Stratified 70/30 train/test split (by species x sex).
peng <- peng %>% group_by(species, sex) %>%
  mutate(split = ifelse(runif(n()) < 0.7, "train", "test")) %>% ungroup()
train <- filter(peng, split == "train")
test  <- filter(peng, split == "test")

formulas <- list(
  "Measurements only"     = male ~ bill_length_mm + bill_depth_mm +
                                   flipper_length_mm + body_mass_g,
  "Measurements + species" = male ~ species + bill_length_mm + bill_depth_mm +
                                   flipper_length_mm + body_mass_g
)

cv_accuracy <- function(f, data, k = 5) {
  folds <- sample(rep(1:k, length.out = nrow(data)))
  mean(sapply(1:k, function(i) {
    fit <- glm(f, data = data[folds != i, ], family = binomial)
    p <- predict(fit, data[folds == i, ], type = "response")
    mean((p > 0.5) == data$male[folds == i])
  }))
}

perf <- list(); rocs <- list()
for (nm in names(formulas)) {
  fit  <- glm(formulas[[nm]], data = train, family = binomial)
  prob <- predict(fit, test, type = "response")
  roc  <- roc_points(prob, test$male)
  rocs[[nm]] <- roc %>% mutate(model = nm)
  perf[[nm]] <- tibble(
    model         = nm,
    cv5_accuracy  = cv_accuracy(formulas[[nm]], train),
    test_accuracy = mean((prob > 0.5) == test$male),
    test_auc      = auc_from_roc(roc),
    aic           = AIC(fit),
    n_train       = nrow(train),
    n_test        = nrow(test)
  )
  if (nm == "Measurements + species") {
    write_csv(tidy(fit, conf.int = TRUE, exponentiate = TRUE),
              "results/logit_coefficients.csv")
  }
}
perf <- bind_rows(perf)
write_csv(perf, "results/logit_performance.csv")

roc_df <- bind_rows(rocs) %>%
  left_join(perf %>% select(model, test_auc), by = "model") %>%
  mutate(model = sprintf("%s (AUC = %.2f)", model, test_auc))

p6 <- ggplot(roc_df, aes(fpr, tpr, colour = model)) +
  geom_abline(linetype = "dotted", colour = "grey50") +
  geom_step(linewidth = 1, direction = "vh") +
  coord_equal() +
  scale_colour_manual(values = c("#C2553B", "#2F6DB5")) +
  labs(x = "False positive rate", y = "True positive rate", colour = NULL,
       title = "Predicting sex: ROC curves on the held-out test set") +
  theme_project() +
  theme(legend.position = "bottom", legend.direction = "vertical")
ggsave("figures/fig6_roc.png", p6, width = 6, height = 6.5, dpi = 200)

message("Logistic regression done.")
print(perf)
