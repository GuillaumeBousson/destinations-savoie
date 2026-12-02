for (script in c("R/01_telecharger.R", "R/02_preparer.R", "R/03_typologie.R",
                 "R/04_figures.R", "R/05_appli.R")) {
  message("\n== ", script)
  source(script, encoding = "UTF-8")
}
