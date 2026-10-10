# Spécification du dashboard — Analyse des ventes retail

Un seul fichier `.pbix`, trois pages de rapport plus une page de méthode. Le principe directeur : **une page = une question de décision**, pas une page par table de données.

---

## Modèle sémantique

Schéma en étoile strict, 1 table de faits et 3 dimensions. Aucune relation bidirectionnelle, aucune relation many-to-many.

```
              dim_date (marquée comme table de dates)
                   │ 1
                   │
                   ▼ *
dim_magasin ──1──* fait_ventes *──1── dim_produit
```

| Table | Grain | Volumétrie | Rôle |
|---|---|---|---|
| `fait_ventes` | 1 ligne = 1 produit sur 1 ticket | ~418 000 lignes | mesures additives uniquement |
| `dim_date` | 1 jour | 730 lignes | time intelligence, saison commerciale |
| `dim_magasin` | 1 magasin | 16 lignes | format, surface, région |
| `dim_produit` | 1 SKU | 437 lignes | catégorie, marque, segment prix |

Règles de modélisation appliquées :
- les colonnes de la table de faits sont masquées dans le volet de champs, seules les mesures sont exposées ;
- aucun ratio n'est stocké en colonne (un taux de marge stocké s'agrège faux) ;
- `taux_remise` et `flag_promo` restent dans les faits car ils varient à la ligne ;
- mode d'importation (Import), pas de DirectQuery : 418 k lignes tiennent largement en mémoire et le moteur VertiPaq compresse le tout sous 15 Mo.

---

## Page 1 — Saisonnalité et pilotage temporel

**Question tranchée** : quand le chiffre d'affaires et la marge se font-ils réellement, et sur quelles catégories ?

| Zone | Visuel | Mesures |
|---|---|---|
| Bandeau KPI | 4 cartes | `CA HT`, `Marge HT`, `Taux de marge %`, `Panier moyen` |
| Corps gauche | Courbe CA + colonnes marge, axe `annee_mois` | `CA HT`, `Marge HT` |
| Corps droite | Matrice mois × catégorie, mise en forme conditionnelle | `Indice saisonnier` |
| Bas gauche | Barres horizontales, mois triés | `Part du mois dans l'année %` |
| Bas droite | Courbe lissée | `Moyenne mobile 3 mois` |
| Segments | `region`, `format_magasin`, `categorie`, plage de dates | — |

**Point de vigilance affiché dans le rapport** : une zone de texte pilotée par la mesure `Message historique` prévient l'utilisateur quand la comparaison N-1 n'est pas calculable. Sur 18 mois de données (janvier 2025 → juin 2026), le comparable annuel n'existe que pour janvier–juin 2026. La matrice de saisonnalité utilise `Indice saisonnier`, qui divise le CA de chaque mois par son nombre d'occurrences — sans cette normalisation, le premier semestre apparaît deux fois plus gros qu'il ne l'est.

## Page 2 — Marge par catégorie

**Question tranchée** : où se crée et où se détruit la marge ?

| Zone | Visuel | Mesures |
|---|---|---|
| Haut | Nuage de points : part du CA (X) × taux de marge (Y), taille = marge absolue | `Part du CA %`, `Taux de marge %`, `Marge HT` |
| Milieu gauche | Barres empilées CA vs marge par catégorie | `Part du CA %`, `Part de la marge %` |
| Milieu droite | Tableau : catégorie, CA, marge, taux, `Indice de contribution marge`, écart vs réseau | — |
| Bas | Barres divergentes promo vs hors promo par catégorie | `Taux de marge promo %`, `Taux de marge hors promo %`, `Destruction de marge promo` |
| Détail | Drill-through vers sous-catégorie puis marque | — |

L'indice de contribution marge (part de la marge ÷ part du CA) est la mesure la plus lisible pour un comité commercial : au-dessus de 1, la catégorie rapporte plus qu'elle ne pèse.

## Page 3 — Classement des magasins

**Question tranchée** : quels magasins sur-performent réellement, une fois neutralisé l'effet de taille ?

| Zone | Visuel | Mesures |
|---|---|---|
| Haut | Tableau classé : rang CA, rang densité, rang marge, `Ecart taille / efficacite` | `Rang CA`, `Rang densite`, `Rang marge` |
| Gauche | Nuage : surface (X) × CA au m² (Y), couleur = format | `CA au m2` |
| Droite | Carte géographique par ville, taille = CA, couleur = écart de marge | `Ecart de marge vs reseau (pts)` |
| Bas | Matrice magasin × catégorie en écarts de mix | `Ecart de mix (pts)`, `Statut de mix` |
| Latéral | Étiquette de synthèse | `Diagnostic magasin` |

Le double classement CA / CA au m² est le cœur de la page : il fait apparaître que le premier magasin en volume n'est que huitième en densité, ce qu'un classement unique masque complètement.

## Page 4 — Méthode et limites

Page volontairement incluse dans le livrable : périmètre, règles de nettoyage, écarts de réconciliation, limites connues (voir README). Un dashboard sans page de méthode se fait démonter au premier comité.

---

## Conventions visuelles

- Palette : bleu ardoise pour le CA, vert pour la marge positive, terre cuite pour les écarts négatifs. Pas plus de trois teintes porteuses de sens.
- Aucun camembert au-delà de trois parts ; barres empilées à la place.
- Info-bulles personnalisées (page tooltip) sur chaque visuel de catégorie, montrant l'historique 18 mois du SKU ou de la catégorie survolée.
- Bookmarks : bouton de bascule « vue valeur / vue taux » sur les pages 2 et 3.
- Tri par défaut toujours explicite ; jamais de tri alphabétique subi sur un axe temporel.

## Performance

- Toutes les mesures d'itération (`SUMX`, `MEDIANX`, `RANKX`) sont limitées à `VALUES()` ou `ALLSELECTED()` sur une dimension, jamais sur la table de faits complète.
- `Quadrant assortiment` est une mesure et non une colonne calculée : elle doit réagir aux segments de période et de magasin. Contrepartie assumée : le visuel matrice sur 437 SKU met environ 400 ms à se rafraîchir.
- Agrégations pré-calculées côté SQL pour les vues lourdes (`v_matrice_assortiment`, `v_saisonnalite`), utilisées en table de secours si le rendu dépasse la seconde.
