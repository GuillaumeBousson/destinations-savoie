# Une table par commune de Savoie et Haute-Savoie, dans le découpage communal de 2026 :
# population et résidences secondaires (recensement), lits marchands (Insee),
# emploi salarié touristique (Urssaf).

library(dplyr)
library(tidyr)
library(readxl)
library(sf)
source("R/config.R")

dir.create(DOSSIER_PROPRE, showWarnings = FALSE)

nombre <- function(x) as.numeric(gsub(",", ".", x))


# Passage au découpage 2026 ----------------------------------------------------
# Beaucoup de communes nouvelles ont été créées en 2016, 2017 et 2019 (Les Belleville,
# Courchevel, Val-Cenis...). Les fichiers anciens doivent être ramenés aux codes actuels.

evenements <- read.csv(file.path(DOSSIER_BRUT, "cog_evenements_communes.csv"),
                       colClasses = "character", encoding = "UTF-8") |>
  filter(TYPECOM_AV == "COM", TYPECOM_AP == "COM", COM_AV != COM_AP,
         substr(COM_AV, 1, 2) %in% DEPARTEMENTS)

code_actuel <- function(code, geographie) {
  passage <- evenements |>
    filter(DATE_EFF > paste0(geographie, "-01-01")) |>
    distinct(COM_AV, COM_AP)
  # deux passes suffisent : une commune fusionnée en 2016 peut l'être de nouveau en 2019
  for (i in 1:2) {
    nouveau <- passage$COM_AP[match(code, passage$COM_AV)]
    code <- ifelse(is.na(nouveau), code, nouveau)
  }
  code
}


# Contours et noms -------------------------------------------------------------

communes <- bind_rows(
  st_read(file.path(DOSSIER_BRUT, "communes_73.geojson"), quiet = TRUE),
  st_read(file.path(DOSSIER_BRUT, "communes_74.geojson"), quiet = TRUE)
) |>
  select(code, nom) |>
  mutate(departement = substr(code, 1, 2))


# Recensement : population et résidences secondaires ---------------------------

recensement <- read.csv(file.path(DOSSIER_BRUT, "recensement_series_historiques",
                                  "base-cc-serie-historique-2022.CSV"),
                        sep = ";", colClasses = "character") |>
  filter(substr(CODGEO, 1, 2) %in% DEPARTEMENTS) |>
  transmute(
    code = CODGEO,
    population_2011 = nombre(P11_POP), population_2022 = nombre(P22_POP),
    residences_secondaires_2011 = nombre(P11_RSECOCC),
    residences_secondaires_2022 = nombre(P22_RSECOCC)
  )


# Capacité d'hébergement marchand -----------------------------------------------
# Convention habituelle pour compter les lits : 2 par chambre d'hôtel, 3 par emplacement
# de camping ; les résidences de tourisme et villages vacances donnent directement leurs lits.

lire_ancien_format <- function(fichier, annee, geographie = annee) {
  a <- substr(annee, 3, 4)
  donnees <- if (grepl("\\.xls$", fichier)) {
    read_excel(fichier, sheet = "COM", skip = 5)
  } else {
    read.csv(fichier, sep = ";", colClasses = c(CODGEO = "character"))
  }
  donnees |>
    filter(substr(CODGEO, 1, 2) %in% DEPARTEMENTS) |>
    transmute(
      code = code_actuel(CODGEO, geographie),
      annee = as.integer(annee),
      chambres_hotel = nombre(.data[[paste0("HTCH", a)]]),
      emplacements_camping = nombre(.data[[paste0("CPGE", a)]]),
      lits_collectifs = nombre(.data[[paste0("VVLIT", a)]]) + nombre(.data[[paste0("RTLIT", a)]]) +
        nombre(.data[[paste0("AJCSLIT", a)]])
    )
}

lire_format_2026 <- function(fichier) {
  brut <- read_excel(fichier, sheet = "COM", col_names = FALSE, skip = 1, col_types = "text")
  brut |>
    filter(substr(...1, 1, 2) %in% DEPARTEMENTS) |>
    transmute(
      code = ...1,
      annee = 2026L,
      chambres_hotel = nombre(...3),
      emplacements_camping = nombre(...20),
      # villages vacances, résidences de tourisme, auberges de jeunesse : places-lits
      lits_collectifs = nombre(...34) + nombre(...37) + nombre(...40)
    )
}

capacite <- bind_rows(
  # le fichier 2016 est encore dans le découpage de 2015
  lire_ancien_format(file.path(DOSSIER_BRUT, "capacite_2016", "base-cc-tourisme-2016.xls"), "2016", "2015"),
  lire_ancien_format(file.path(DOSSIER_BRUT, "capacite_2019", "base-cc-tourisme-2019-geo2019.xls"), "2019"),
  lire_ancien_format(file.path(DOSSIER_BRUT, "capacite_2023", "base-cc-tourisme-2023-geo2023.csv"), "2023"),
  lire_format_2026(file.path(DOSSIER_BRUT, "capacite_2026", "TOUR_CAP.xlsx"))
) |>
  group_by(code, annee) |>
  summarise(across(everything(), sum), .groups = "drop") |>
  mutate(lits_marchands = 2 * chambres_hotel + 3 * emplacements_camping + lits_collectifs)


# Emploi salarié touristique (Urssaf, au 31 décembre) --------------------------

ACTIVITES <- c(
  "5510Z" = "hébergement", "5520Z" = "hébergement", "5530Z" = "hébergement", "5590Z" = "hébergement",
  "5610A" = "restauration", "5610B" = "restauration", "5610C" = "restauration", "5630Z" = "restauration",
  "4939C" = "remontées mécaniques"
)

urssaf <- read.csv(file.path(DOSSIER_BRUT, "urssaf_effectifs_commune_ape.csv"),
                   sep = ";", colClasses = "character", encoding = "UTF-8")

emploi <- urssaf |>
  select(code = code_commune, code_ape, starts_with("effectifs_salaries_")) |>
  pivot_longer(starts_with("effectifs_salaries_"), names_to = "annee", values_to = "salaries",
               names_prefix = "effectifs_salaries_", names_transform = as.integer) |>
  mutate(salaries = coalesce(nombre(salaries), 0),
         activite = coalesce(ACTIVITES[code_ape], "autres activités")) |>
  group_by(code, annee, activite) |>
  summarise(salaries = sum(salaries), .groups = "drop")


# Table finale ------------------------------------------------------------------

emploi_large <- emploi |>
  filter(annee %in% c(2006, 2015, 2025)) |>
  mutate(touristique = activite != "autres activités") |>
  group_by(code, annee) |>
  summarise(total = sum(salaries),
            touristique = sum(salaries[touristique]),
            remontees = sum(salaries[activite == "remontées mécaniques"]),
            .groups = "drop") |>
  pivot_wider(names_from = annee, values_from = c(total, touristique, remontees),
              names_glue = "emploi_{.value}_{annee}")

capacite_large <- capacite |>
  filter(annee %in% c(2016, 2026)) |>
  select(code, annee, lits_marchands, chambres_hotel) |>
  pivot_wider(names_from = annee, values_from = c(lits_marchands, chambres_hotel))

destinations <- communes |>
  left_join(recensement, by = "code") |>
  left_join(capacite_large, by = "code") |>
  left_join(emploi_large, by = "code") |>
  mutate(
    across(starts_with(c("lits_", "chambres_", "emploi_")), \(x) coalesce(x, 0)),
    lits_residences_secondaires = 5 * residences_secondaires_2022,
    lits_touristiques = lits_marchands_2026 + lits_residences_secondaires,
    # nombre de lits touristiques pour 100 habitants
    fonction_touristique = 100 * lits_touristiques / population_2022,
    part_lits_froids = lits_residences_secondaires / lits_touristiques,
    part_emploi_touristique = emploi_touristique_2025 / emploi_total_2025
  )

saveRDS(destinations, file.path(DOSSIER_PROPRE, "destinations.rds"))
saveRDS(emploi, file.path(DOSSIER_PROPRE, "emploi.rds"))
saveRDS(capacite, file.path(DOSSIER_PROPRE, "capacite.rds"))


# Contrôles ---------------------------------------------------------------------

cat(nrow(destinations), "communes\n")

capacite |>
  group_by(annee) |>
  summarise(communes = n_distinct(code), chambres_hotel = sum(chambres_hotel),
            lits_marchands = sum(lits_marchands)) |>
  print()

destinations |>
  st_drop_geometry() |>
  arrange(desc(lits_touristiques)) |>
  select(nom, population_2022, lits_marchands_2026, lits_residences_secondaires,
         fonction_touristique, emploi_touristique_2006, emploi_touristique_2025) |>
  head(12) |>
  print()
