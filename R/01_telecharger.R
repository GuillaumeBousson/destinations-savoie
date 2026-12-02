source("R/config.R")

dir.create(DOSSIER_BRUT, recursive = TRUE, showWarnings = FALSE)

telecharger <- function(url, fichier) {
  destination <- file.path(DOSSIER_BRUT, fichier)
  if (file.exists(destination)) return("déjà là")
  zip_attendu <- grepl("\\.zip$", fichier)

  resultat <- tryCatch({
    curl::curl_download(url, destination, mode = "wb")
    # un zip commence par "PK" : sinon le site a renvoyé une page d'erreur
    if (zip_attendu && !identical(readBin(destination, "raw", 2), charToRaw("PK"))) {
      file.remove(destination)
      "ÉCHEC : le site a renvoyé une page web"
    } else {
      "OK"
    }
  }, error = function(e) paste("ÉCHEC :", conditionMessage(e)))

  if (grepl("^OK", resultat) && zip_attendu) {
    unzip(destination, exdir = file.path(DOSSIER_BRUT, sub("\\.zip$", "", fichier)))
  }
  resultat
}

a_telecharger <- c(
  setNames(paste0(URL_INSEE, FICHIERS_CAPACITE), paste0("capacite_", names(FICHIERS_CAPACITE), ".zip")),
  "recensement_series_historiques.zip" = paste0(URL_INSEE, FICHIER_RP),
  "cog_evenements_communes.csv"        = paste0(URL_INSEE, FICHIER_COG),
  "urssaf_effectifs_commune_ape.csv"   = URL_URSSAF,
  "communes_73.geojson"                = sprintf(URL_CONTOURS, "73"),
  "communes_74.geojson"                = sprintf(URL_CONTOURS, "74")
)

statut <- mapply(telecharger, a_telecharger, names(a_telecharger))

bilan <- data.frame(
  fichier = names(a_telecharger),
  statut  = unname(statut),
  mo      = round(file.size(file.path(DOSSIER_BRUT, names(a_telecharger))) / 1e6, 1)
)
print(bilan, right = FALSE)
