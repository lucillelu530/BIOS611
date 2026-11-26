# BIOS 611 final project - Palmer Penguins
# Usage (inside the Docker container):
#   make report.pdf    build everything and render the report
#   make clean         remove all generated files
#
# Each target lists the script that makes it and the data it reads, so make
# only rebuilds what is out of date.

.PHONY: all clean figures

all: report.pdf

# ---- data -------------------------------------------------------------------
data/raw/penguins_raw.csv: scripts/00_get_data.R
	Rscript scripts/00_get_data.R

data/derived/penguins_clean.csv results/data_summary.csv results/missingness.csv: \
		scripts/01_clean_data.R data/raw/penguins_raw.csv
	Rscript scripts/01_clean_data.R

# ---- exploratory figures (Q1-Q3) ---------------------------------------------
figures/fig1_bill_simpson.png figures/fig2_body_mass.png figures/fig3_isotopes.png \
results/bill_correlations.csv results/isotope_anova.csv: \
		scripts/02_eda_figures.R scripts/utils.R data/derived/penguins_clean.csv
	Rscript scripts/02_eda_figures.R

# ---- PCA + k-means (Q4-Q5) ---------------------------------------------------
figures/fig4_pca.png figures/fig5_kmeans.png \
results/pca_variance.csv results/pca_loadings.csv results/kmeans_selection.csv \
results/kmeans_vs_species.csv results/kmeans_ari.csv: \
		scripts/03_pca_clustering.R scripts/utils.R data/derived/penguins_clean.csv
	Rscript scripts/03_pca_clustering.R

# ---- logistic regression (Q6) ------------------------------------------------
figures/fig6_roc.png results/logit_coefficients.csv results/logit_performance.csv: \
		scripts/04_sex_classification.R scripts/utils.R data/derived/penguins_clean.csv
	Rscript scripts/04_sex_classification.R

FIGURES = figures/fig1_bill_simpson.png figures/fig2_body_mass.png \
          figures/fig3_isotopes.png figures/fig4_pca.png \
          figures/fig5_kmeans.png figures/fig6_roc.png

RESULTS = results/data_summary.csv results/missingness.csv \
          results/bill_correlations.csv results/isotope_anova.csv \
          results/pca_variance.csv results/pca_loadings.csv \
          results/kmeans_selection.csv results/kmeans_vs_species.csv \
          results/kmeans_ari.csv results/logit_coefficients.csv \
          results/logit_performance.csv

figures: $(FIGURES)

# ---- report -----------------------------------------------------------------
report.pdf: report.Rmd $(FIGURES) $(RESULTS)
	Rscript -e 'rmarkdown::render("report.Rmd", output_file = "report.pdf")'

clean:
	rm -rf data figures results report.pdf report.tex \
	       report.log report_files
