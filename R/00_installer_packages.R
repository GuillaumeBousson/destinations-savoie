packages <- c("curl", "dplyr", "tidyr", "readxl", "sf", "FactoMineR", "ggplot2", "scales",
              "shiny", "bslib", "leaflet", "shinylive")
manquants <- setdiff(packages, rownames(installed.packages()))
if (length(manquants) > 0) install.packages(manquants)
