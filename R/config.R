DEPARTEMENTS <- c("73", "74")

DOSSIER_BRUT    <- "data/brut"
DOSSIER_PROPRE  <- "data/propre"
DOSSIER_APPLI   <- "appli"

# Emploi salarié privé au 31 décembre, par commune et code APE (Urssaf, 2006-2025)
URL_URSSAF <- paste0(
  "https://open.urssaf.fr/api/explore/v2.1/catalog/datasets/",
  "etablissements-et-effectifs-salaries-au-niveau-commune-x-ape-last/exports/csv",
  "?delimiter=%3B&where=", utils::URLencode("code_departement in ('73','74')", reserved = TRUE)
)

# Capacité des communes en hébergement touristique (Insee). Le format change en 2024.
URL_INSEE <- "https://www.insee.fr/fr/statistiques/fichier/"
FICHIERS_CAPACITE <- c(
  "2016" = "2021703/base-cc-tourisme-2016.zip",
  "2019" = "2021703/base-cc-tourisme-2019-geo2019.zip",
  "2023" = "2021703/base-cc-tourisme-2023-geo2023-CSV.zip",
  "2026" = "2021703/ds_tour_cap_2026_geo2026_XLSX.zip"
)

# Recensement : séries historiques (population, résidences secondaires)
FICHIER_RP <- "8582555/base-cc-serie-historique-2022_csv.zip"

# Code officiel géographique 2026 : fusions et changements de code depuis 1943
FICHIER_COG <- "8740222/v_mvt_commune_2026.csv"

URL_CONTOURS <- "https://geo.api.gouv.fr/departements/%s/communes?fields=nom,code,population&format=geojson&geometry=contour"
