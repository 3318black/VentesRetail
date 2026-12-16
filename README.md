# Analyse des ventes retail — 18 mois

Dix-huit mois de transactions de 16 magasins réunis dans un rapport Power BI de six pages : saisonnalité, marge par catégorie, classement des magasins, mix magasin contre réseau, et trois recommandations d'assortiment chiffrées.

**Stack** : SQL Server (T-SQL) → Power Query → modèle en étoile → DAX → Power BI Desktop.

![Page Synthèse du rapport](docs/img/synthese.png)

> **Données synthétiques.** Le jeu de données est généré, mais il reproduit une structure réaliste : mix catégoriel d'hypermarché généraliste, saisonnalité par profil de produit, distribution de Pareto sur les rotations, écart de marge entre marque de distributeur et marque nationale, promotions sur 14 % des lignes, 0,9 % de retours. Des anomalies y sont injectées volontairement (identifiants mal saisis, prix manquants) pour que l'étape de nettoyage SQL traite de vrais défauts.

---

## Périmètre

| Élément | Valeur |
|---|---|
| Période | janvier 2025 – juin 2026 (18 mois, 547 jours) |
| Magasins | 16, en 3 formats : hypermarché, supermarché, proximité |
| Références | 437 SKU, 8 catégories, 23 sous-catégories, 6 marques |
| Lignes de ticket | 418 000 |
| CA HT | 4,78 M€ |
| Taux de marge brute | 24,2 % |

---

## Contenu du dépôt

```
.
├── rapport/VentesRetail.pbix          rapport fini, 6 pages
├── VentesRetail.pbip                  projet Power BI au format texte (PBIP)
├── VentesRetail.SemanticModel/        modèle sémantique en TMDL, 65 mesures
├── VentesRetail.Report/               coquille de rapport du format PBIP
├── data/                              fait_ventes, dim_magasin, dim_produit (CSV)
├── sql/
│   ├── 01_staging_nettoyage.sql       ingestion, contrôles qualité, quarantaine
│   ├── 02_modele_etoile.sql           dim_date, dimensions, table de faits, index
│   └── 03_vues_analytiques.sql        saisonnalité, matrice d'assortiment, classements
├── dax/
│   ├── mesures.dax                    bibliothèque de mesures, en 9 blocs
│   └── correctif_*.dax                deux correctifs documentés (voir plus bas)
└── docs/
    ├── spec_dashboard.md              maquette des pages, modèle sémantique
    └── recommandations_assortiment.md les trois recommandations chiffrées
```

Les six pages du rapport : **Synthèse**, **Saisonnalité**, **Marge par catégorie**, **Classement magasins**, **Mix magasins**, **Méthode et limites**.

---

## Architecture

```
CSV / exports caisse
        │
        ▼
  stg.*  ────────────  nettoyage, déduplication, quarantaine des orphelins,
        │              contrôles qualité tracés avant/après
        ▼
  dwh.*  ────────────  modèle en étoile : 1 fait + 3 dimensions,
        │              vues analytiques pour la logique lourde
        ▼
 Power Query ────────  typage, suppression des colonnes techniques
        │
        ▼
Modèle sémantique ───  relations 1-* uniquement, colonnes de faits masquées
        │
        ▼
      DAX ──────────   mesures uniquement, aucun ratio stocké
        │
        ▼
   6 pages de rapport
```

---

## Les décisions techniques qui structurent le projet

**1. Ne pas lire de la croissance comme de la saisonnalité.** Sur 18 mois, janvier à juin sont observés deux fois et juillet à décembre une seule. Une somme par mois calendaire surpondère le premier semestre de 100 %. Une première version divisait chaque mois par son nombre d'occurrences. Le correctif du 11 décembre va plus loin : le CA progresse de 11,4 % entre le premier semestre 2025 et le premier semestre 2026, et cette croissance gonflait encore l'indice du premier semestre. L'indice est désormais calculé sur 2025 seul, une fenêtre de 12 mois homogène (`Indice saisonnier (base 2025)`).

**2. Neutraliser l'effet de taille dans le classement des magasins.** Classer par chiffre d'affaires revient à classer par surface. Le rapport produit trois classements simultanés (CA, CA/m², taux de marge). Depuis le correctif du 15 octobre, la densité n'est comparée qu'entre magasins du même format : entre un hypermarché et un magasin de proximité, le CA/m² reflète le format, pas la gestion.

**3. Rendre les quadrants d'assortiment dynamiques.** `Quadrant assortiment` est une mesure DAX, pas une colonne calculée : les seuils sont des médianes recalculées selon les filtres actifs. Un SKU peut être « à délister » au niveau national et « à développer » sur une région. Une colonne calculée aurait figé le diagnostic.

---

## Ouvrir le projet

Le plus simple : ouvrir **`rapport/VentesRetail.pbix`** dans Power BI Desktop. Les données sont incluses dans le fichier.

Pour partir du format texte, suivre [`LISEZ_MOI.md`](LISEZ_MOI.md) : ouvrir `VentesRetail.pbip`, puis faire pointer le paramètre `CheminDonnees` vers le dossier `data` de votre copie.

Pour rejouer la partie SQL : exécuter les trois scripts de `sql/` dans l'ordre, après avoir adapté les chemins de `BULK INSERT`. Les contrôles qualité de chaque script doivent indiquer zéro ligne rejetée et un CA réconcilié au centime entre `stg.ventes_brut` et `dwh.fait_ventes`.

> Le `.pbix` date du 4 décembre 2026, avant le correctif saisonnier du 11. Ce correctif est intégré au modèle PBIP. Pour l'appliquer au `.pbix`, ouvrir `dax/correctif_indice_saisonnier.dax` dans la vue Requête DAX, puis mettre à jour le modèle.

---

## Limites connues

Elles sont détaillées dans [`docs/recommandations_assortiment.md`](docs/recommandations_assortiment.md). Les trois principales :

- **Un seul mois de décembre observé.** L'indice saisonnier de fin d'année repose sur une observation unique : il est indicatif, pas confirmé statistiquement.
- **Comparaison annuelle partielle.** Le YoY n'existe que sur janvier–juin 2026. Hors de cette fenêtre, les mesures concernées renvoient délibérément `BLANK()` plutôt qu'un zéro trompeur.
- **Pas de données de stock ni d'élasticité.** Une rotation faible peut traduire une rupture chronique. Les scénarios de délistage et de basculement vers la marque de distributeur reposent donc sur des hypothèses de report, paramétrables et affichées dans le rapport.
