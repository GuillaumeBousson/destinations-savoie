# Prépare les données de l'application, puis l'exporte en site statique (docs/)
# avec shinylive : l'application tourne ensuite dans le navigateur, sans serveur.

library(dplyr)
library(sf)
source("R/config.R")

destinations <- readRDS(file.path(DOSSIER_PROPRE, "destinations.rds"))
emploi <- readRDS(file.path(DOSSIER_PROPRE, "emploi.rds"))
capacite <- readRDS(file.path(DOSSIER_PROPRE, "capacite.rds"))

# Des contours allégés : l'application se charge dans le navigateur, chaque Mo compte
communes <- destinations |>
  st_transform(2154) |>
  st_simplify(dTolerance = 120, preserveTopology = TRUE) |>
  st_transform(4326) |>
  mutate(
    evolution_lits_marchands = ifelse(lits_marchands_2016 >= 100,
                                      lits_marchands_2026 / lits_marchands_2016 - 1, NA),
    evolution_emploi = ifelse(emploi_touristique_2015 >= 20,
                              emploi_touristique_2025 / emploi_touristique_2015 - 1, NA)
  ) |>
  select(code, nom, departement, profil, population_2022, lits_marchands_2016, lits_marchands_2026,
         lits_residences_secondaires, lits_touristiques, fonction_touristique, part_lits_froids,
         emploi_total_2025, emploi_touristique_2015, emploi_touristique_2025,
         part_emploi_touristique, evolution_lits_marchands, evolution_emploi)

emploi_tourisme <- emploi |>
  filter(activite != "autres activités", code %in% communes$code)

dir.create(file.path(DOSSIER_APPLI, "donnees"), recursive = TRUE, showWarnings = FALSE)
saveRDS(list(communes = communes, emploi = emploi_tourisme, capacite = capacite),
        file.path(DOSSIER_APPLI, "donnees", "destinations.rds"))

message("Données de l'application : ",
        round(file.size(file.path(DOSSIER_APPLI, "donnees", "destinations.rds")) / 1e6, 1), " Mo")

shinylive::export(DOSSIER_APPLI, "docs")
