# Typologie des destinations : ACP puis classification ascendante hiérarchique.
# On ne garde que les communes ayant au moins 1 000 lits touristiques ; en dessous,
# le tourisme reste marginal et les indicateurs deviennent très instables.

library(dplyr)
library(sf)
library(FactoMineR)
source("R/config.R")

SEUIL_LITS <- 1000

destinations <- readRDS(file.path(DOSSIER_PROPRE, "destinations.rds"))

# Les évolutions sont en log pour que +100 % et -50 % pèsent autant.
# Les petites constantes évitent les divisions par zéro dans les communes peu équipées.
indicateurs <- destinations |>
  st_drop_geometry() |>
  filter(lits_touristiques >= SEUIL_LITS) |>
  transmute(
    code,
    fonction_touristique = log10(fonction_touristique),
    part_lits_froids,
    part_hotellerie = ifelse(lits_marchands_2026 > 0, 2 * chambres_hotel_2026 / lits_marchands_2026, 0),
    part_emploi_touristique = coalesce(part_emploi_touristique, 0),
    part_remontees = ifelse(emploi_touristique_2025 > 0, emploi_remontees_2025 / emploi_touristique_2025, 0),
    evolution_lits_marchands = log((lits_marchands_2026 + 50) / (lits_marchands_2016 + 50)),
    evolution_emploi = log((emploi_touristique_2025 + 20) / (emploi_touristique_2015 + 20)),
    evolution_residences_secondaires = log((residences_secondaires_2022 + 10) / (residences_secondaires_2011 + 10))
  )

acp <- PCA(select(indicateurs, -code), ncp = 5, graph = FALSE)
print(round(acp$eig[1:5, ], 1))
print(round(acp$var$coord[, 1:3], 2))

# Cinq classes : au-delà, les groupes deviennent trop petits pour être décrits
classes <- HCPC(acp, nb.clust = 5, consol = TRUE, graph = FALSE)
indicateurs$classe <- classes$data.clust$clust

# Les numéros de classe dépendent de l'algorithme : on nomme chaque classe d'après
# ce qui la distingue, pour que les noms restent justes si les données changent.
profils <- indicateurs |>
  group_by(classe) |>
  summarise(across(-code, median), communes = n())

nommer <- function(p) {
  noms <- rep(NA_character_, nrow(p))
  noms[which.max(p$fonction_touristique)] <- "Grande station"
  libres <- is.na(noms)
  noms[libres][which.min(p$evolution_lits_marchands[libres])] <- "Hébergement marchand en recul"
  libres <- is.na(noms)
  noms[libres][which.max(p$part_hotellerie[libres])] <- "Ville"
  libres <- is.na(noms)
  noms[libres][which.min(p$part_lits_froids[libres])] <- "Lac et campings"
  noms[is.na(noms)] <- "Station thermale ou de vallée"
  noms
}

profils$profil <- nommer(profils)
print(as.data.frame(profils), digits = 2)

typologie <- indicateurs |>
  left_join(select(profils, classe, profil), by = "classe") |>
  select(code, profil)

destinations <- destinations |>
  select(-any_of("profil")) |>
  left_join(typologie, by = "code") |>
  mutate(profil = coalesce(profil, "Peu touristique"))

saveRDS(destinations, file.path(DOSSIER_PROPRE, "destinations.rds"))
saveRDS(profils, file.path(DOSSIER_PROPRE, "profils.rds"))

count(st_drop_geometry(destinations), profil) |> print()
