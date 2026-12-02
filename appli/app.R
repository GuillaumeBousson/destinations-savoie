library(shiny)
library(bslib)
library(leaflet)
library(sf)
library(dplyr)
library(tidyr)
library(ggplot2)

donnees <- readRDS("donnees/destinations.rds")
communes <- donnees$communes
emploi <- donnees$emploi
capacite <- donnees$capacite

BLEU <- "#1b4f72"

COULEURS_PROFILS <- c(
  "Grande station" = "#1b4f72",
  "Hébergement marchand en recul" = "#c0392b",
  "Station thermale ou de vallée" = "#5dade2",
  "Lac et campings" = "#48a868",
  "Ville" = "#7f7f7f",
  "Peu touristique" = "#e6e6e6"
)

INDICATEURS <- c(
  "Profil de destination" = "profil",
  "Lits touristiques pour 100 habitants" = "fonction_touristique",
  "Part des lits en résidences secondaires" = "part_lits_froids",
  "Évolution des lits marchands, 2016-2026" = "evolution_lits_marchands",
  "Évolution de l'emploi touristique, 2015-2025" = "evolution_emploi"
)

DESCRIPTIONS <- c(
  "Grande station" = "Le tourisme fait vivre la commune. On y compte souvent plus de dix lits touristiques par habitant, et la majorité des salariés travaillent dans l'hébergement, la restauration ou les remontées mécaniques. L'emploi y progresse nettement, alors que le nombre de lits marchands recule légèrement.",
  "Hébergement marchand en recul" = "Surtout de petites stations, où plus de la moitié des lits marchands ont disparu depuis 2016. L'hébergement repose désormais presque entièrement sur les résidences secondaires, des lits souvent occupés quelques semaines par an.",
  "Station thermale ou de vallée" = "Villes thermales, communes de fond de vallée au pied des domaines skiables. Le tourisme compte, mais il ne domine pas l'économie locale, et l'hébergement est surtout fait de résidences secondaires.",
  "Lac et campings" = "Les bords de lac et les communes de plein air. Les campings y tiennent une place qu'ils n'ont nulle part ailleurs, ce qui en fait les communes où la part des lits marchands est la plus forte.",
  "Ville" = "Annecy, Chambéry, Annemasse… Beaucoup de lits en valeur absolue, mais rapportés à la population, le tourisme reste secondaire. L'hôtellerie y concentre presque toute l'offre marchande.",
  "Peu touristique" = "Communes de moins de 1 000 lits touristiques, laissées hors de la classification."
)

pourcent <- function(x, signe = FALSE) {
  texte <- paste0(formatC(100 * x, format = "f", digits = 0, big.mark = " "), " %")
  if (signe) texte <- ifelse(x > 0, paste0("+", texte), texte)
  ifelse(is.na(x), "–", texte)
}

entier <- function(x) formatC(round(x), format = "d", big.mark = " ")

couleurs_carte <- function(indicateur, valeurs) {
  switch(indicateur,
    profil = colorFactor(unname(COULEURS_PROFILS), levels = names(COULEURS_PROFILS)),
    fonction_touristique = colorBin("Blues", valeurs, bins = c(0, 25, 100, 500, 1000, Inf)),
    part_lits_froids = colorBin("Oranges", valeurs, bins = c(0, 0.5, 0.75, 0.9, 1)),
    colorBin("RdBu", valeurs, bins = c(-1, -0.25, -0.05, 0.05, 0.25, 1, Inf), na.color = "#f2f2f2")
  )
}

theme_set(
  theme_minimal(base_size = 13) +
    theme(panel.grid.minor = element_blank(), legend.position = "top",
          plot.title = element_text(face = "bold", size = 13))
)


ui <- page_navbar(
  title = "Destinations des Savoie",
  theme = bs_theme(version = 5, primary = BLEU, base_font = font_collection("system-ui", "sans-serif")),
  id = "onglets",
  fillable = "Carte",

  nav_panel(
    "Carte",
    layout_sidebar(
      sidebar = sidebar(
        width = 300,
        selectInput("indicateur", "Indicateur", choices = INDICATEURS),
        p("Cliquez sur une commune pour afficher son portrait.", class = "text-muted small"),
        p("Sources : Insee (recensement, capacité d'hébergement), Urssaf (emploi salarié au 31 décembre).",
          class = "text-muted small")
      ),
      card(full_screen = TRUE, leafletOutput("carte", height = "75vh"))
    )
  ),

  nav_panel(
    "Portrait d'une destination",
    layout_columns(
      col_widths = c(4, 8),
      selectizeInput("commune", NULL, choices = NULL, width = "100%"),
      uiOutput("resume")
    ),
    uiOutput("chiffres"),
    layout_columns(
      col_widths = c(7, 5),
      card(card_header("Emploi salarié touristique au 31 décembre"), plotOutput("graphique_emploi", height = 320),
           card_footer(class = "small text-muted", "Fin 2020, les stations de ski étaient fermées.")),
      card(card_header("Lits marchands"), plotOutput("graphique_lits", height = 320))
    ),
    card(card_header("À comparer avec des destinations du même profil"), tableOutput("comparaison"))
  ),

  nav_panel(
    "Les profils",
    p("Les communes qui comptent au moins 1 000 lits touristiques ont été classées à partir de huit indicateurs",
      "(poids du tourisme, part des lits froids, type d'hébergement, emploi, évolutions récentes),",
      "par une analyse en composantes principales suivie d'une classification ascendante hiérarchique."),
    uiOutput("profils"),
    card(card_header("Valeurs médianes par profil"), tableOutput("tableau_profils"))
  ),

  nav_panel(
    "À propos",
    card(
      card_body(
        h5("Données"),
        tags$ul(
          tags$li("Population et résidences secondaires : Insee, recensements 2011 et 2022."),
          tags$li("Hôtels, campings, résidences de tourisme : Insee, capacité des communes en hébergement touristique, 2016 à 2026."),
          tags$li("Emploi : Urssaf, salariés du secteur privé au 31 décembre par commune et activité, 2006 à 2025."),
          tags$li("Toutes les communes sont ramenées au découpage de 2026.")
        ),
        h5("Conventions"),
        p("Les lits touristiques sont comptés de façon habituelle : 2 par chambre d'hôtel, 3 par emplacement",
          "de camping, 5 par résidence secondaire, et le nombre de lits déclaré pour les résidences de tourisme",
          "et villages vacances. L'emploi touristique regroupe l'hébergement, la restauration, les débits de",
          "boissons et les remontées mécaniques."),
        h5("Limites"),
        p("Aucune donnée publique ne mesure la fréquentation réelle à l'échelle d'une station : ces indicateurs",
          "décrivent une capacité d'accueil et des emplois, pas des nuitées. L'emploi est mesuré au 31 décembre,",
          "en pleine saison d'hiver : il sous-estime le poids de l'été, en particulier au bord des lacs. Enfin, le",
          "passage à la déclaration sociale nominative entre 2016 et 2021 a modifié la mesure des effectifs."),
        p(a("Code source sur GitHub", href = "https://github.com/GuillaumeBousson/destinations-savoie", target = "_blank"))
      )
    )
  )
)


server <- function(input, output, session) {

  choix <- setNames(communes$code, paste0(communes$nom, " (", communes$departement, ")"))
  choix <- choix[order(names(choix))]
  updateSelectizeInput(session, "commune", choices = choix, selected = "74056", server = TRUE)

  output$carte <- renderLeaflet({
    leaflet(communes, options = leafletOptions(minZoom = 8)) |>
      addProviderTiles(providers$Esri.WorldGrayCanvas) |>
      fitBounds(5.6, 45.05, 7.2, 46.42)
  })

  # Dans le navigateur, la carte met un moment à s'afficher : on attend
  # qu'elle soit prête avant d'y dessiner les communes.
  carte_prete <- reactiveVal(FALSE)
  observeEvent(input$carte_bounds, carte_prete(TRUE), once = TRUE)

  observe({
    req(carte_prete())
    indicateur <- input$indicateur
    valeurs <- communes[[indicateur]]
    palette <- couleurs_carte(indicateur, valeurs)
    titre <- names(INDICATEURS)[INDICATEURS == indicateur]

    format_legende <- if (indicateur %in% c("part_lits_froids", "evolution_lits_marchands", "evolution_emploi")) {
      labelFormat(transform = function(x) 100 * x, suffix = " %")
    } else {
      labelFormat(big.mark = " ")
    }

    leafletProxy("carte", data = communes) |>
      clearShapes() |>
      clearControls() |>
      addPolygons(
        layerId = ~code, fillColor = palette(valeurs), fillOpacity = 0.8,
        color = "white", weight = 0.6,
        label = ~nom,
        highlightOptions = highlightOptions(weight = 2, color = "#333333", bringToFront = TRUE)
      ) |>
      addLegend("topright", pal = palette, values = valeurs, title = titre,
                labFormat = format_legende, opacity = 0.8, na.label = "non calculé")
  })

  observeEvent(input$carte_shape_click, {
    updateSelectizeInput(session, "commune", choices = choix, selected = input$carte_shape_click$id, server = TRUE)
    nav_select("onglets", "Portrait d'une destination")
  })

  commune <- reactive({
    req(input$commune)
    filter(communes, code == input$commune)
  })

  output$resume <- renderUI({
    com <- commune()
    texte <- if (com$profil == "Peu touristique") {
      paste0(com$nom, " compte ", entier(com$lits_touristiques), " lits touristiques. Le tourisme y reste marginal.")
    } else {
      paste0(com$nom, " compte ", entier(com$lits_touristiques), " lits touristiques, soit ",
             entier(com$fonction_touristique), " pour 100 habitants. ",
             pourcent(com$part_lits_froids), " sont des lits en résidences secondaires.")
    }
    div(class = "pt-1",
        span(class = "badge fs-6 me-2", style = paste0("background:", COULEURS_PROFILS[[com$profil]], ";",
                                                       if (com$profil == "Peu touristique") "color:#333;"),
             com$profil),
        span(texte))
  })

  output$chiffres <- renderUI({
    com <- commune()
    layout_columns(
      fill = FALSE,
      value_box("Population (2022)", entier(com$population_2022), theme = "light"),
      value_box("Lits marchands (2026)", entier(com$lits_marchands_2026),
                p(paste("2016 :", entier(com$lits_marchands_2016))), theme = "light"),
      value_box("Lits en résidences secondaires (2022)", entier(com$lits_residences_secondaires), theme = "light"),
      value_box("Salariés du tourisme (2025)", entier(com$emploi_touristique_2025),
                p(paste("Depuis 2015 :", pourcent(com$evolution_emploi, signe = TRUE))), theme = "light")
    )
  })

  output$graphique_emploi <- renderPlot({
    serie <- filter(emploi, code == input$commune)
    validate(need(sum(serie$salaries) > 0, "Aucun salarié du tourisme recensé dans cette commune."))
    ggplot(serie, aes(annee, salaries, fill = activite)) +
      geom_col(width = 0.8) +
      scale_fill_manual(values = c("hébergement" = BLEU, "remontées mécaniques" = "#e59866",
                                   "restauration" = "#5dade2"),
                        labels = function(x) paste0(toupper(substr(x, 1, 1)), substring(x, 2))) +
      scale_x_continuous(breaks = seq(2006, 2025, 3)) +
      labs(x = NULL, y = NULL, fill = NULL)
  })

  output$graphique_lits <- renderPlot({
    lits <- capacite |>
      filter(code == input$commune) |>
      transmute(annee,
                `Hôtels` = 2 * chambres_hotel,
                `Campings` = 3 * emplacements_camping,
                `Résidences de tourisme, villages vacances` = lits_collectifs) |>
      pivot_longer(-annee, names_to = "type", values_to = "lits")
    validate(need(sum(lits$lits) > 0, "Aucun hébergement marchand recensé dans cette commune."))
    ggplot(lits, aes(factor(annee), lits, fill = type)) +
      geom_col(width = 0.6) +
      scale_fill_manual(values = c("Hôtels" = BLEU, "Campings" = "#48a868",
                                   "Résidences de tourisme, villages vacances" = "#5dade2")) +
      scale_y_continuous(labels = function(x) entier(x)) +
      labs(x = NULL, y = NULL, fill = NULL) +
      guides(fill = guide_legend(ncol = 1))
  })

  output$comparaison <- renderTable({
    com <- commune()
    voisines <- communes |>
      st_drop_geometry() |>
      filter(profil == com$profil) |>
      mutate(ecart = abs(log1p(lits_touristiques) - log1p(com$lits_touristiques))) |>
      arrange(ecart) |>
      head(8)
    voisines |>
      transmute(
        Commune = ifelse(code == com$code, paste0("<b>", nom, "</b>"), nom),
        `Lits touristiques` = entier(lits_touristiques),
        `Pour 100 habitants` = entier(fonction_touristique),
        `Lits en résidences secondaires` = pourcent(part_lits_froids),
        `Salariés du tourisme` = entier(emploi_touristique_2025),
        `Évolution de l'emploi` = pourcent(evolution_emploi, signe = TRUE)
      )
  }, sanitize.text.function = identity, striped = TRUE, width = "100%", align = "lrrrrr")

  output$profils <- renderUI({
    cartes <- lapply(setdiff(names(COULEURS_PROFILS), "Peu touristique"), function(profil) {
      exemples <- communes |>
        st_drop_geometry() |>
        filter(profil == !!profil) |>
        arrange(desc(lits_touristiques)) |>
        pull(nom)
      card(
        card_header(span(style = paste0("color:", COULEURS_PROFILS[[profil]], "; font-weight:600"), profil),
                    span(class = "text-muted small ms-2", paste(length(exemples), "communes"))),
        p(DESCRIPTIONS[[profil]]),
        p(class = "small text-muted", "Par exemple : ", paste(head(exemples, 5), collapse = ", "))
      )
    })
    do.call(layout_columns, c(list(col_widths = 6), cartes))
  })

  output$tableau_profils <- renderTable({
    communes |>
      st_drop_geometry() |>
      filter(profil != "Peu touristique") |>
      group_by(Profil = profil) |>
      summarise(
        Communes = n(),
        `Lits pour 100 habitants` = entier(median(fonction_touristique)),
        `Lits en résidences secondaires` = pourcent(median(part_lits_froids)),
        `Part de l'emploi dans le tourisme` = pourcent(median(part_emploi_touristique, na.rm = TRUE)),
        `Évolution des lits marchands` = pourcent(median(evolution_lits_marchands, na.rm = TRUE), signe = TRUE)
      ) |>
      arrange(match(Profil, names(COULEURS_PROFILS)))
  }, striped = TRUE, width = "100%", align = "lrrrrr")
}

shinyApp(ui, server)
