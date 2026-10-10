# Guide de construction des visuels

Le modèle, les relations et les 62 mesures sont déjà en place à l'ouverture du projet. Il reste à poser les visuels. Comptez 3 à 4 heures pour les quatre pages.

Notation : `Champ → Puits`. Les mesures sont rangées dans des dossiers d'affichage numérotés (`01 Socle`, `02 Saisonnalité`, etc.) dans le volet Données.

---

## Avant de commencer : trois vérifications

1. **Le CA total doit valoir 4 784 598 €.** Posez une carte avec `CA HT`. Si l'écart existe, l'import CSV a mal typé les décimales — vérifiez que le paramètre de culture `en-US` est bien appliqué dans les étapes Power Query.
2. **`Indice saisonnier` doit donner 151 pour décembre et 82 pour août.** Posez une matrice `nom_mois` en lignes, `Indice saisonnier` en valeurs. Si décembre affiche une valeur autour de 60, la normalisation ne s'applique pas et toute la page 1 sera fausse.
3. **`dim_date` doit être marquée comme table de dates.** Elle l'est dans le fichier livré, mais vérifiez-le après le premier rafraîchissement : clic droit sur la table → « Marquer comme table de dates » doit apparaître cochée sur la colonne `date`.

---

## Page 1 — Saisonnalité

**Bandeau de titre.** Zone de texte, ou carte avec `Titre dynamique`.

**Quatre cartes en haut**, alignées sur une grille : `CA HT`, `Marge HT`, `Taux de marge %`, `Panier moyen`.

**Graphique en courbes et histogramme groupé** (moitié gauche) :
- `annee_mois` → Axe X
- `CA HT` → Valeurs de colonne
- `Taux de marge %` → Valeurs de ligne
- Axe secondaire à formater en pourcentage, plage forcée de 15 % à 35 % pour que la courbe ne s'écrase pas.

**Matrice** (moitié droite) :
- `nom_mois` → Lignes (le tri par `mois` est déjà configuré, ne le touchez pas)
- `categorie` → Colonnes
- `Indice saisonnier` → Valeurs
- Mise en forme conditionnelle → Échelle de couleurs, minimum 60 en gris, milieu 100 en blanc, maximum 200 en bleu foncé. C'est le visuel signature de la page.

**Histogramme horizontal** (bas gauche) : `nom_mois` → Axe Y, `Part du mois dans l'année %` → Valeurs, tri décroissant par valeur.

**Zone de texte dynamique** (bas droite) : insérez une carte avec `Message historique`. Elle reste vide sauf quand la comparaison N-1 n'est pas calculable, et affiche alors l'avertissement. C'est le détail qui montre que la limite des 18 mois a été traitée et pas subie.

**Segments** : `region`, `format_magasin`, `categorie`, et un segment de plage de dates sur `date`.

---

## Page 2 — Marge par catégorie

**Nuage de points** (haut, sur toute la largeur) :
- `categorie` → Détails
- `Part du CA %` → Axe X
- `Taux de marge %` → Axe Y
- `Marge HT` → Taille
- Ajoutez deux lignes de référence dans le volet Analyse : une verticale à 12,5 % (la moyenne si les huit catégories pesaient également) et une horizontale à 24,2 % (le taux réseau). Les quatre zones ainsi créées se lisent immédiatement.

**Histogramme empilé à 100 %** (milieu gauche) : `categorie` → Axe X, avec `Part du CA %` et `Part de la marge %` → Valeurs. L'écart entre les deux barres est le message.

**Tableau** (milieu droite) : `categorie`, `CA HT`, `Marge HT`, `Taux de marge %`, `Indice de contribution marge`, `Ecart de marge vs reseau (pts)`. Mise en forme conditionnelle sur la dernière colonne via `Couleur ecart marge` (Format → Couleur de police → Mise en forme conditionnelle → Style de format « Valeur du champ »).

**Histogramme groupé** (bas) : `categorie` → Axe X, `Taux de marge promo %` et `Taux de marge hors promo %` → Valeurs. Les barres négatives sur Boissons, Frais et Entretien constituent le constat le plus fort du rapport.

**Drill-through** : créez une page masquée avec `sous_categorie` puis `marque` en filtre de niveau extraction sur `categorie`.

---

## Page 3 — Classement des magasins

**Tableau classé** (haut) : `nom_magasin`, `format_magasin`, `CA HT`, `Rang CA`, `CA au m2`, `Rang densite`, `Taux de marge %`, `Rang marge`, `Ecart taille / efficacite`, `Diagnostic magasin`. Tri par `Rang CA` croissant. La colonne d'écart est le cœur de la page : elle fait apparaître les magasins gros mais peu denses.

**Nuage de points** (gauche) : `nom_magasin` → Détails, `surface_m2` → Axe X, `CA au m2` → Axe Y, `format_magasin` → Légende. Activez les étiquettes de données sur les points extrêmes uniquement.

**Carte** (droite) : `ville` → Emplacement, `CA HT` → Taille bulle, `Ecart de marge vs reseau (pts)` → Couleur de saturation, dégradé rouge-vert divergent centré sur zéro.

**Matrice des écarts de mix** (bas) : `nom_magasin` → Lignes, `categorie` → Colonnes, `Ecart de mix (pts)` → Valeurs, échelle de couleurs divergente centrée sur zéro. Cette matrice porte la troisième recommandation.

---

## Page 4 — Méthode et limites

Pas de visuel, ou presque. Des zones de texte reprenant le contenu de `README.md` (section Limites connues) et de `docs/recommandations_assortiment.md` (section Limites méthodologiques). Ajoutez :
- un segment `param_Transfert[Taux]` avec, à côté, des cartes affichant `Nb SKU a delister`, `CA du quadrant A`, `Seuil de transfert rentable %` et `Marge liberee si delistage` ;
- une phrase expliquant que déplacer le curseur sous 67 % fait basculer le gain en perte.

Ce petit simulateur interactif vaut plus, en entretien, qu'un graphique supplémentaire : il montre que vous avez identifié l'hypothèse critique au lieu de la masquer.

---

## Finition

- Thème : Affichage → Thèmes → Personnaliser, définissez les couleurs 1 à 3 sur `#2E4B6B` (bleu ardoise), `#1F7A5A` (vert marge) et `#B3452F` (terre cuite).
- Alignement : activez la grille magnétique (Affichage → Aligner sur la grille) avant de poser quoi que ce soit.
- Info-bulles : créez une page au format Info-bulle avec un mini-graphique de `CA HT` par `annee_mois`, puis affectez-la aux visuels de catégorie.
- Interactions : sur la page 3, désactivez le filtrage croisé de la carte vers le tableau, sinon un clic sur une ville vide le classement.

## Export en .pbix

Fichier → Enregistrer sous → sélectionnez le type « Fichier Power BI (\*.pbix) ». Vous obtenez le livrable unique attendu. Conservez le dossier PBIP en parallèle : c'est lui qui est versionnable dans Git, et c'est un argument technique en soi.
