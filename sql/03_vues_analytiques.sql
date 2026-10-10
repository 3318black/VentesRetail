/* =============================================================================
   ETAPE 3 : Vues analytiques
   Ces vues portent la logique metier lourde (fenetrage, quadrants) cote SQL
   pour alleger le modele Power BI. Tout ce qui doit reagir aux filtres du
   dashboard reste en DAX.
   ========================================================================== */

/* ---------------------------------------------------------------------------
   3.1 SAISONNALITE NORMALISEE
   Piege majeur de la periode 18 mois : janvier a juin sont observes 2 fois,
   juillet a decembre 1 seule fois. Une simple somme par mois surpondere le
   premier semestre de +100 %. On divise donc par le nombre d'occurrences.
--------------------------------------------------------------------------- */
DROP VIEW IF EXISTS dwh.v_saisonnalite;
GO
CREATE VIEW dwh.v_saisonnalite AS
WITH base AS (
    SELECT d.mois, d.nom_mois, p.categorie,
           SUM(f.ca_ht)    AS ca,
           SUM(f.marge_ht) AS marge,
           COUNT(DISTINCT d.annee) AS nb_occurrences
    FROM dwh.fait_ventes f
    JOIN dwh.dim_date    d ON d.date_key   = f.date_key
    JOIN dwh.dim_produit p ON p.produit_id = f.produit_id
    GROUP BY d.mois, d.nom_mois, p.categorie
),
normalise AS (
    SELECT *, ca / nb_occurrences AS ca_moy_mois, marge / nb_occurrences AS marge_moy_mois
    FROM base
)
SELECT
    mois, nom_mois, categorie, nb_occurrences,
    CAST(ca_moy_mois AS DECIMAL(14,2))    AS ca_moyen_mois,
    CAST(marge_moy_mois AS DECIMAL(14,2)) AS marge_moyenne_mois,
    CAST(100.0 * ca_moy_mois
         / AVG(ca_moy_mois) OVER (PARTITION BY categorie) AS DECIMAL(6,1)) AS indice_saisonnier,
    CAST(100.0 * marge_moy_mois / NULLIF(ca_moy_mois, 0) AS DECIMAL(6,2))  AS taux_marge_pct
FROM normalise;
GO

/* ---------------------------------------------------------------------------
   3.2 MATRICE ASSORTIMENT : rotation x taux de marge
   Rotation = unites vendues par mois et par magasin actif -> comparable
   entre un hyper et une proximite.
   Quadrants (medianes du reseau comme seuils) :
       A - Delister    : rotation faible + marge faible
       B - Niche       : rotation faible + marge forte  -> a conserver, cibler
       C - Trafic      : rotation forte + marge faible  -> negocier / MDD
       D - Developper  : rotation forte + marge forte   -> etendre le facing
--------------------------------------------------------------------------- */
DROP VIEW IF EXISTS dwh.v_matrice_assortiment;
GO
CREATE VIEW dwh.v_matrice_assortiment AS
WITH sku AS (
    SELECT
        p.produit_id, p.libelle_produit, p.categorie, p.sous_categorie,
        p.marque, p.type_marque, p.segment_prix,
        SUM(f.ca_ht)                    AS ca,
        SUM(f.marge_ht)                 AS marge,
        SUM(f.quantite)                 AS unites,
        COUNT(DISTINCT f.magasin_id)    AS nb_magasins,
        COUNT(DISTINCT LEFT(CAST(f.date_key AS CHAR(8)), 6)) AS nb_mois
    FROM dwh.fait_ventes f
    JOIN dwh.dim_produit p ON p.produit_id = f.produit_id
    GROUP BY p.produit_id, p.libelle_produit, p.categorie, p.sous_categorie,
             p.marque, p.type_marque, p.segment_prix
),
calc AS (
    SELECT *,
        CAST(100.0 * marge / NULLIF(ca, 0) AS DECIMAL(6,2))                     AS taux_marge,
        CAST(1.0 * unites / NULLIF(nb_mois * nb_magasins, 0) AS DECIMAL(10,3))  AS rotation_mois_magasin
    FROM sku
),
seuils AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rotation_mois_magasin) OVER () AS med_rotation,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY taux_marge)            OVER () AS med_marge
    FROM calc
)
SELECT c.*,
    s.med_rotation, s.med_marge,
    CASE
        WHEN c.rotation_mois_magasin <  s.med_rotation AND c.taux_marge <  s.med_marge THEN 'A - Delister'
        WHEN c.rotation_mois_magasin <  s.med_rotation AND c.taux_marge >= s.med_marge THEN 'B - Niche'
        WHEN c.rotation_mois_magasin >= s.med_rotation AND c.taux_marge <  s.med_marge THEN 'C - Trafic'
        ELSE 'D - Developper'
    END AS quadrant,
    /* substituabilite : combien de references resteraient dans la sous-categorie */
    (SELECT COUNT(*) FROM calc c2 WHERE c2.sous_categorie = c.sous_categorie) - 1 AS refs_alternatives
FROM calc c CROSS JOIN seuils s;
GO

/* ---------------------------------------------------------------------------
   3.3 CLASSEMENT MAGASINS
   Le classement par CA seul favorise mecaniquement les hypermarches.
   On produit donc 3 classements : CA, densite (CA/m2) et taux de marge.
--------------------------------------------------------------------------- */
DROP VIEW IF EXISTS dwh.v_classement_magasins;
GO
CREATE VIEW dwh.v_classement_magasins AS
WITH perf AS (
    SELECT
        m.magasin_id, m.nom_magasin, m.ville, m.region, m.format_magasin, m.surface_m2,
        SUM(f.ca_ht)                                   AS ca,
        SUM(f.marge_ht)                                AS marge,
        COUNT(DISTINCT f.ticket_id)                    AS nb_tickets,
        SUM(CASE WHEN f.flag_promo = 1 THEN f.ca_ht ELSE 0 END) AS ca_promo
    FROM dwh.fait_ventes f
    JOIN dwh.dim_magasin m ON m.magasin_id = f.magasin_id
    GROUP BY m.magasin_id, m.nom_magasin, m.ville, m.region, m.format_magasin, m.surface_m2
),
kpi AS (
    SELECT *,
        CAST(100.0 * marge / NULLIF(ca, 0)     AS DECIMAL(6,2)) AS taux_marge,
        CAST(ca / NULLIF(surface_m2, 0)        AS DECIMAL(12,2)) AS ca_par_m2,
        CAST(ca / NULLIF(nb_tickets, 0)        AS DECIMAL(10,2)) AS panier_moyen,
        CAST(100.0 * ca_promo / NULLIF(ca, 0)  AS DECIMAL(6,2)) AS part_ca_promo
    FROM perf
)
SELECT *,
    RANK() OVER (ORDER BY ca         DESC) AS rang_ca,
    RANK() OVER (ORDER BY ca_par_m2  DESC) AS rang_densite,
    RANK() OVER (ORDER BY taux_marge DESC) AS rang_marge,
    RANK() OVER (PARTITION BY format_magasin ORDER BY ca_par_m2 DESC) AS rang_densite_dans_format,
    RANK() OVER (ORDER BY ca DESC) - RANK() OVER (ORDER BY ca_par_m2 DESC) AS ecart_taille_efficacite
FROM kpi;
GO

/* ---------------------------------------------------------------------------
   3.4 ECARTS DE MIX : chaque magasin vs le reseau
   Base de la recommandation de localisation de l'assortiment.
--------------------------------------------------------------------------- */
DROP VIEW IF EXISTS dwh.v_ecarts_mix;
GO
CREATE VIEW dwh.v_ecarts_mix AS
WITH mag_cat AS (
    SELECT f.magasin_id, p.categorie, SUM(f.ca_ht) AS ca
    FROM dwh.fait_ventes f JOIN dwh.dim_produit p ON p.produit_id = f.produit_id
    GROUP BY f.magasin_id, p.categorie
),
part_mag AS (
    SELECT magasin_id, categorie,
           100.0 * ca / SUM(ca) OVER (PARTITION BY magasin_id) AS part_magasin
    FROM mag_cat
),
part_res AS (
    SELECT categorie, 100.0 * SUM(ca) / SUM(SUM(ca)) OVER () AS part_reseau
    FROM mag_cat GROUP BY categorie
)
SELECT
    m.nom_magasin, m.format_magasin, pm.categorie,
    CAST(pm.part_magasin AS DECIMAL(6,2)) AS part_magasin_pct,
    CAST(pr.part_reseau  AS DECIMAL(6,2)) AS part_reseau_pct,
    CAST(pm.part_magasin - pr.part_reseau AS DECIMAL(6,2)) AS ecart_points,
    CASE WHEN pm.part_magasin - pr.part_reseau < -3 THEN 'Sous-represente'
         WHEN pm.part_magasin - pr.part_reseau >  3 THEN 'Sur-represente'
         ELSE 'Conforme' END AS statut
FROM part_mag pm
JOIN part_res pr ON pr.categorie = pm.categorie
JOIN dwh.dim_magasin m ON m.magasin_id = pm.magasin_id;
GO

/* ---------------------------------------------------------------------------
   3.5 EFFICACITE PROMOTIONNELLE
--------------------------------------------------------------------------- */
DROP VIEW IF EXISTS dwh.v_efficacite_promo;
GO
CREATE VIEW dwh.v_efficacite_promo AS
SELECT
    p.categorie,
    SUM(CASE WHEN f.flag_promo = 1 THEN f.ca_ht    ELSE 0 END) AS ca_promo,
    SUM(CASE WHEN f.flag_promo = 0 THEN f.ca_ht    ELSE 0 END) AS ca_hors_promo,
    SUM(CASE WHEN f.flag_promo = 1 THEN f.marge_ht ELSE 0 END) AS marge_promo,
    SUM(CASE WHEN f.flag_promo = 0 THEN f.marge_ht ELSE 0 END) AS marge_hors_promo,
    CAST(100.0 * SUM(CASE WHEN f.flag_promo = 1 THEN f.marge_ht ELSE 0 END)
         / NULLIF(SUM(CASE WHEN f.flag_promo = 1 THEN f.ca_ht ELSE 0 END), 0) AS DECIMAL(6,2)) AS taux_marge_promo,
    CAST(100.0 * SUM(CASE WHEN f.flag_promo = 0 THEN f.marge_ht ELSE 0 END)
         / NULLIF(SUM(CASE WHEN f.flag_promo = 0 THEN f.ca_ht ELSE 0 END), 0) AS DECIMAL(6,2)) AS taux_marge_hors_promo,
    SUM(f.montant_remise) AS investissement_promo
FROM dwh.fait_ventes f
JOIN dwh.dim_produit p ON p.produit_id = f.produit_id
GROUP BY p.categorie;
GO
