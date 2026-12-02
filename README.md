# Destinations de montagne des Savoie

Quel poids a le tourisme dans chaque commune de Savoie et de Haute-Savoie ? Comment ont évolué
ses emplois et son hébergement depuis quinze ans ? Et peut-on regrouper les destinations en
quelques grands profils, pour qu'une station se compare à celles qui lui ressemblent plutôt qu'à
la moyenne départementale ?

J'ai essayé d'y répondre avec trois sources publiques, réunies à l'échelle des 552 communes des
deux départements :

- le **recensement** (Insee) pour la population et les résidences secondaires ;
- la **capacité des communes en hébergement touristique** (Insee) pour les hôtels, campings,
  résidences de tourisme et villages vacances, de 2016 à 2026 ;
- les **effectifs salariés par commune et par activité** (Urssaf), de 2006 à 2025.

**[Ouvrir l'application](https://guillaumebousson.github.io/destinations-savoie/)** : une carte,
le portrait de chaque commune et la description des profils. Elle tourne directement dans le
navigateur, sans serveur : au premier chargement, il faut compter jusqu'à une minute, le temps de
télécharger R et les packages.

## Ce qui ressort

**L'emploi touristique a presque doublé.** Fin 2025, l'hébergement, la restauration et les remontées
mécaniques emploient 70 000 salariés dans les deux départements, contre 37 000 fin 2006. Une partie
de la hausse entre 2016 et 2021 tient au changement de mode de déclaration des employeurs, mais la
progression est nette avant comme après.

![](figures/emploi_touristique.png)

**Les lits marchands reculent, les résidences secondaires progressent.** Les hôtels, campings et
résidences de tourisme offrent environ 279 000 lits en 2026, 6 % de moins qu'en 2016. Dans le même
temps, le nombre de résidences secondaires a augmenté de 12 % entre 2011 et 2022. Dans les grandes
stations, plus de quatre lits touristiques sur cinq sont désormais des lits de résidences
secondaires, souvent occupés quelques semaines par an.

**Cinq profils de destinations.** Les 154 communes qui comptent au moins 1 000 lits touristiques
se répartissent en cinq groupes : les grandes stations, les communes où l'hébergement marchand
s'effondre, les stations thermales ou de vallée, les bords de lac et les villes.

![](figures/carte_profils.png)

![](figures/lits_par_profil.png)

## Méthode

Les lits touristiques sont comptés de la façon habituelle : 2 par chambre d'hôtel, 3 par
emplacement de camping, 5 par résidence secondaire, et le nombre de lits déclaré pour les
résidences de tourisme et les villages vacances. Rapportés à la population, ils donnent le taux de
fonction touristique.

Beaucoup de communes ont fusionné entre 2016 et 2019 (Les Belleville, Courchevel, Val-Cenis...).
Toutes les données sont ramenées au découpage communal de 2026 à partir du fichier des
événements du Code officiel géographique.

La typologie repose sur une analyse en composantes principales de huit indicateurs (poids du
tourisme, part des lits froids, part de l'hôtellerie, part de l'emploi dans le tourisme et dans
les remontées mécaniques, évolutions des lits, de l'emploi et des résidences secondaires), suivie
d'une classification ascendante hiérarchique. Les communes de moins de 1 000 lits sont laissées de
côté : le tourisme y reste marginal et les évolutions deviennent très instables.

## Limites

Aucune donnée publique ne mesure la fréquentation réelle d'une station : ces indicateurs décrivent
une capacité d'accueil et des emplois, pas des nuitées. L'emploi est mesuré au 31 décembre, en
pleine saison d'hiver, ce qui sous-estime le poids de l'été, en particulier au bord des lacs. Les
résidences secondaires du recensement incluent aussi les logements occasionnels.

## Reproduire

Avec R (4.3 ou plus récent), depuis le projet `destinations-savoie.Rproj` :

```r
source("R/00_installer_packages.R")
source("lancer_tout.R")
```

| Script | Rôle |
|---|---|
| `R/01_telecharger.R` | télécharge les données brutes |
| `R/02_preparer.R` | harmonise les communes et construit les indicateurs |
| `R/03_typologie.R` | ACP et classification |
| `R/04_figures.R` | graphiques de ce README |
| `R/05_appli.R` | prépare les données de l'application et l'exporte avec shinylive |

L'application elle-même est dans `appli/app.R`.
