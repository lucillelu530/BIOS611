# BIOS 611 Data Science Project: Size, Shape and Sex in Palmer Penguins

This project uses an open dataset to ask six questions about how three
Antarctic penguin species (Adelie, Chinstrap, Gentoo) differ in body size, bill
shape, diet and sex. It combines exploratory graphics with three methods from
the course:

| Question | Method | Figure |
|---|---|---|
| Q1. How are bill length and depth related, and does species change the answer? | Correlation (Simpson's paradox) | `fig1_bill_simpson.png` |
| Q2. How does body mass differ by species and sex? | Grouped comparison, t-tests | `fig2_body_mass.png` |
| Q3. Do the species have different diets (blood stable isotopes)? | One-way ANOVA | `fig3_isotopes.png` |
| Q4. Is there low-dimensional structure in the body measurements? | **PCA** | `fig4_pca.png` |
| Q5. Would an unsupervised method rediscover the species? | **k-means**, silhouette, adjusted Rand index | `fig5_kmeans.png` |
| Q6. Can we predict a penguin's sex from its measurements? | **Logistic regression**, 5-fold CV, test-set ROC/AUC | `fig6_roc.png` |

All results are written up in `report.pdf`, which is built from `report.Rmd`.

## Data source

Palmer Penguins: raw data from the Palmer Station Antarctica LTER program,
collected by Dr. Kristen Gorman between 2007 and 2009 (344 penguins, 17
variables). It is released under a CC0 licence.

* Gorman K.B., Williams T.D., Fraser W.R. (2014). *PLoS ONE* 9(3): e90081.
* Horst A.M., Hill A.P., Gorman K.B. (2020). `palmerpenguins` R package,
  <https://allisonhorst.github.io/palmerpenguins/>

`scripts/00_get_data.R` downloads `penguins_raw.csv` from the package's GitHub
repository. If there is no internet connection, it falls back to the identical
copy that ships inside the `palmerpenguins` R package installed in the Docker
image. No data files are committed to this repository.

## How to build and run

You need [Docker](https://www.docker.com/) and git. Nothing else needs to be
installed on your computer.

```bash
# 1. Get the code
git clone https://github.com/lucillelu530/BIOS611.git
cd BIOS611

# 2. Build the environment (first build takes several minutes)
docker build . -t lucille-611

# 3. Start RStudio Server, with this folder mounted inside the container
docker run --rm -p 8787:8787 \
    -e PASSWORD=bios611 \
    -v "$(pwd)":/home/rstudio/project \
    lucille-611
```

Then open <http://localhost:8787> in a browser and log in with user
`rstudio` and password `bios611`.

### Generate the report

In RStudio, open the **Terminal** tab (not the Console) and run:

```bash
cd ~/project
make report.pdf
```

This downloads the data, runs every analysis script in order, writes all
figures and tables, and renders `report.pdf` into the project folder. Because
the folder is mounted, the PDF also appears on your own computer.

Other targets:

```bash
make figures   # only the six figures
make clean     # delete every generated file (data, figures, results, report)
make           # same as make report.pdf
```

**Apple Silicon (M1/M2/M3) Macs:** `rocker/rstudio` publishes native ARM
images, so the commands above work unchanged. If you hit a platform error,
add `--platform linux/amd64` to both `docker build` and `docker run`, or swap
the `FROM` line for `amoselb/rstudio-m1`, as suggested in the course rubric.

## Project structure

```
.
├── Dockerfile                      # reproducible R/RStudio + LaTeX environment
├── Makefile                        # pipeline: data -> results/figures -> report
├── README.md
├── report.Rmd                      # the write-up (reads results/ and figures/)
└── scripts/
    ├── utils.R                     # shared helpers: colours, ARI, ROC/AUC
    ├── 00_get_data.R               # -> data/raw/penguins_raw.csv
    ├── 01_clean_data.R             # -> data/derived/penguins_clean.csv, summaries
    ├── 02_eda_figures.R            # Q1-Q3 -> fig1-3, correlations, ANOVA
    ├── 03_pca_clustering.R         # Q4-Q5 -> fig4-5, PCA + k-means tables
    └── 04_sex_classification.R     # Q6    -> fig6, logistic regression tables
```

Generated folders (`data/`, `results/`, `figures/`) and `report.pdf` are
created by `make` and ignored by git (see `.gitignore`).

## Notes for developers

* **Each script has one job** and declares its inputs and outputs in a header
  comment. The Makefile mirrors those dependencies, so editing one script only
  re-runs the steps downstream of it.
* **The report never hard-codes numbers.** `report.Rmd` reads every statistic
  from the CSV files in `results/`, so the text stays in sync with the
  analysis.
* **Random steps are seeded** (`set.seed(611)`): k-means starts and the
  train/test split. Results are identical on every run.
* **Paths are relative** to the project root. Run `make` from the project
  folder, not from `scripts/`.
* **To add a package**, add it to the `install2.r` line in the `Dockerfile`
  and rebuild the image. Do not call `install.packages()` inside scripts.
* **To add an analysis**, write `scripts/05_*.R`, add a Makefile rule listing
  its outputs and inputs, add those outputs to `FIGURES`/`RESULTS`, and
  reference them in `report.Rmd`.
* **Check a fresh clone works** before submitting:
  ```bash
  cd /tmp && git clone https://github.com/lucillelu530/BIOS611.git && cd BIOS611
  docker build . -t lucille-611-test
  docker run --rm -v "$(pwd)":/home/rstudio/project -w /home/rstudio/project \
      lucille-611-test make report.pdf
  ```
