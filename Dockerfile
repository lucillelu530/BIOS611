# BIOS 611 final project environment
# RStudio Server + every R package and system tool the pipeline needs.
#
# Build:  docker build . -t lucille-611
# Run:    see README.md
#
# rocker/rstudio is multi-architecture (works on Intel and Apple Silicon Macs).
# The pinned tag also pins CRAN to a dated snapshot, so package versions are
# the same every time the image is built.
FROM rocker/rstudio:4.4.2

# Restore man pages etc. for a friendlier terminal (optional; never fails the build).
RUN apt-get update \
    && (apt-get install -y unminimize man-db || true) \
    && (yes | unminimize || true) \
    && rm -rf /var/lib/apt/lists/*

# make + LaTeX so that `make report.pdf` can render the R Markdown report to PDF.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
         make \
         texlive-latex-base \
         texlive-latex-recommended \
         texlive-latex-extra \
         texlive-fonts-recommended \
         lmodern \
    && rm -rf /var/lib/apt/lists/*

# R packages used by the scripts and the report.
RUN install2.r --error --skipinstalled \
      readr dplyr tidyr ggplot2 broom cluster patchwork \
      palmerpenguins rmarkdown knitr

# Fail the build early if anything is missing.
RUN Rscript -e 'pk <- c("readr","dplyr","tidyr","ggplot2","broom","cluster","patchwork","palmerpenguins","rmarkdown","knitr"); stopifnot(all(sapply(pk, requireNamespace, quietly = TRUE)))'
