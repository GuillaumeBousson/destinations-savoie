# Les trois graphiques du README.

library(dplyr)
library(tidyr)
library(ggplot2)
library(sf)
source("R/config.R")

dir.create("figures", showWarnings = FALSE)

destinations <- readRDS(file.path(DOSSIER_PROPRE, "destinations.rds"))
emploi <- readRDS(file.path(DOSSIER_PROPRE, "emploi.rds"))
capacite <- readRDS(file.path(DOSSIER_PROPRE, "capacite.rds"))

COULEURS_PROFILS <- c(
  "Grande station" = "#1b4f72",
  "Hébergement marchand en recul" = "#c0392b",
  "Station thermale ou de vallée" = "#5dade2",
  "Lac et campings" = "#48a868",
  "Ville" = "#7f7f7f",
  "Peu touristique" = "#eeeeee"
)

theme_set(
  theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold"),
          plot.title.position = "plot",
          plot.caption = element_text(colour = "grey40", hjust = 0),
          plot.caption.position = "plot",
          panel.grid.minor = element_blank(),
          legend.position = "top")
)


# 1. L'emploi touristique depuis 2006 -------------------------------------------

par_activite <- emploi |>
  filter(activite != "autres activités") |>
  group_by(annee, activite) |>
  summarise(salaries = sum(salaries), .groups = "drop")

graphique <- ggplot(par_activite, aes(annee, salaries / 1000, fill = activite)) +
  geom_col(width = 0.8) +
  scale_fill_manual(values = c("restauration" = "#5dade2", "hébergement" = "#1b4f72",
                               "remontées mécaniques" = "#e59866")) +
  scale_x_continuous(breaks = seq(2006, 2025, 3)) +
  labs(title = "L'emploi touristique a presque doublé en vingt ans",
       subtitle = "Salariés du secteur privé au 31 décembre, Savoie et Haute-Savoie (milliers)",
       x = NULL, y = NULL, fill = NULL,
       caption = paste("Source : Urssaf. Fin 2020, les stations étaient fermées.",
                       "La mesure des effectifs change entre 2016 et 2021 (passage à la DSN)."))
ggsave("figures/emploi_touristique.png", graphique, width = 8, height = 4.8, dpi = 200, bg = "white")


# 2. Carte des profils ------------------------------------------------------------

carte <- destinations |>
  mutate(profil = factor(profil, levels = names(COULEURS_PROFILS)))

graphique <- ggplot(carte) +
  geom_sf(aes(fill = profil), colour = "white", linewidth = 0.1) +
  scale_fill_manual(values = COULEURS_PROFILS) +
  labs(title = "Cinq profils de destinations",
       subtitle = "Classification des 154 communes qui comptent au moins 1 000 lits touristiques",
       fill = NULL, caption = "Sources : Insee, Urssaf. Calculs de l'auteur.") +
  guides(fill = guide_legend(ncol = 2)) +
  theme_void(base_size = 11) +
  theme(plot.title = element_text(face = "bold"), legend.position = "right",
        plot.caption = element_text(colour = "grey40", hjust = 0))
ggsave("figures/carte_profils.png", graphique, width = 8, height = 6.5, dpi = 200, bg = "white")


# 3. Lits marchands et résidences secondaires, par profil -------------------------

evolutions <- destinations |>
  st_drop_geometry() |>
  filter(profil != "Peu touristique") |>
  group_by(profil) |>
  summarise(
    `Lits marchands (2016-2026)` = sum(lits_marchands_2026) / sum(lits_marchands_2016) - 1,
    `Résidences secondaires (2011-2022)` = sum(residences_secondaires_2022) / sum(residences_secondaires_2011) - 1
  ) |>
  pivot_longer(-profil, names_to = "indicateur", values_to = "evolution")

graphique <- ggplot(evolutions, aes(evolution, reorder(profil, evolution), fill = indicateur)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.7) +
  geom_vline(xintercept = 0, colour = "grey30") +
  scale_x_continuous(labels = scales::label_percent(accuracy = 1)) +
  scale_fill_manual(values = c("#1b4f72", "#e59866")) +
  labs(title = "Les lits marchands reculent, les résidences secondaires progressent",
       x = NULL, y = NULL, fill = NULL,
       caption = "Sources : Insee, capacité des communes en hébergement touristique et recensement.")
ggsave("figures/lits_par_profil.png", graphique, width = 8, height = 4.5, dpi = 200, bg = "white")
