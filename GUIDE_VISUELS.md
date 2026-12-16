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

**Tableau classé** (haut) : `nom_magasin`, `format_magasin`, `CA HT`, `Rang CA`, `CA au m2`, `Rang densite`, `Indice densite vs format`, `Taux de marge %`, `Rang marge`, `Diagnostic magasin`. Tri par `Rang CA` croissant. `Rang densite` classe chaque magasin parmi ceux de son format, et `Indice densite vs format` (100 = moyenne du format) est le cœur de la page : il fait apparaître les surfaces sous-exploitées sans pénaliser les hypers, dont le CA/m² est structurellement plus faible. Mise en forme conditionnelle de l'indice : rouge sous 90, vert au-dessus de 100.

**Nuage de points** (bas gauche) : `nom_magasin` → Détails, `surface_m2` → Axe X, `Indice densite vs format` → Axe Y, `format_magasin` → Légende. Lignes constantes Y = 100 (moyenne du format) et Y = 90 (seuil de sous-exploitation). Avec l'indice en Y, les hypers ne sont plus écrasés en bas du graphique.

**Carte « CA HT par ville »** (bas droite) : `ville` → Emplacement, `CA HT` → Taille des bulles. Couleur des bulles (Format → Bulles → Couleurs → fx) en dégradé sur `Ecart de marge vs reseau (pts)` : −1 terre cuite `#B3452F`, 0 gris-bleu `#B8C4CE`, +1 vert `#1F7A5A` (pas de bleu : il désigne les hypers dans le nuage). Info-bulles : `Ecart de marge vs reseau (pts)`, `Nb magasins actifs`. Interaction carte → tableau sur « Aucun ». Paris, Lyon et Toulouse regroupent chacune deux magasins : la bulle est celle de la ville.

**Matrice des écarts de mix** (page dédiée « Mix magasins », la page Classement étant pleine) : `nom_magasin` → Lignes, `categorie` → Colonnes, `Ecart de mix (pts)` → Valeurs, totaux désactivés (la somme des écarts d'un magasin vaut zéro). Couleur d'arrière-plan en dégradé divergent : −6 terre cuite `#B3452F`, 0 gris `#F0EFEC`, +6 bleu `#2A78D6`. Bleu / terre cuite plutôt que vert / rouge : un écart de mix n'est ni bon ni mauvais, et le couple vert / rouge se confond pour les daltoniens. Cette matrice porte la troisième recommandation.

Couleurs des formats, à régler dans le nuage (Format → Marqueurs → Couleurs) : Hypermarché `#2A78D6` (bleu), Supermarché `#EDA100` (ocre), Proximité `#4A3AA7` (violet). Trio validé pour le daltonisme, sans vert (réservé au « bon ») ni terre cuite (réservée aux alertes). Ne pas importer de thème JSON : l'import remet titres et fonds des visuels aux réglages de base.

---

## Page 4 — Méthode et limites

Pas de visuel, ou presque. Des zones de texte reprenant le contenu de `README.md` (section Limites connues) et de `docs/recommandations_assortiment.md` (section Limites méthodologiques). Ajoutez :
- un segment `param_Transfert[Taux]` avec, à côté, des cartes affichant `Nb SKU a delister`, `CA du quadrant A`, `Seuil de transfert rentable %` et `Marge liberee si delistage` ;
- une phrase expliquant que déplacer le curseur sous 59 % (valeur de la mesure `Seuil de transfert rentable %`) fait basculer le gain en perte.

Ce petit simulateur interactif vaut plus, en entretien, qu'un graphique supplémentaire : il montre que vous avez identifié l'hypothèse critique au lieu de la masquer.

---

## Finition

- Couleurs : réglées visuel par visuel. `#2E4B6B` (bleu ardoise), `#1F7A5A` (vert marge), `#B3452F` (terre cuite, réservée aux alertes), `#B8C4CE` (gris-bleu de comparaison). Pas d'import de thème JSON sur un rapport déjà construit : il efface titres et fonds.
- Alignement : activez la grille magnétique (Affichage → Aligner sur la grille) avant de poser quoi que ce soit.
- Info-bulles : créez une page au format Info-bulle avec un mini-graphique de `CA HT` par `annee_mois`, puis affectez-la aux visuels de catégorie.
- Interactions : sur la page 3, désactivez le filtrage croisé de la carte vers le tableau, sinon un clic sur une ville vide le classement.

## Export en .pbix

Fichier → Enregistrer sous → sélectionnez le type « Fichier Power BI (\*.pbix) ». Vous obtenez le livrable unique attendu. Conservez le dossier PBIP en parallèle : c'est lui qui est versionnable dans Git, et c'est un argument technique en soi.
