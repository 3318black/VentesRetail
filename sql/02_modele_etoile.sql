/* =============================================================================
   ETAPE 2 : Modele en etoile (schema dwh)
   1 table de faits au grain "ligne de ticket" + 3 dimensions conformes.
   ========================================================================== */

/* ---------------------------------------------------------------------------
   2.1 DIM_DATE - genere sur 24 mois pour couvrir les 18 mois + marge de calcul
        Indispensable : Power BI exige une table de dates marquee pour la
        time intelligence DAX. Aucune colonne date calculee cote fait.
--------------------------------------------------------------------------- */
DROP TABLE IF EXISTS dwh.dim_date;
CREATE TABLE dwh.dim_date (
    date_key        INT          NOT NULL PRIMARY KEY,   -- AAAAMMJJ
    [date]          DATE         NOT NULL,
    annee           SMALLINT     NOT NULL,
    trimestre       TINYINT      NOT NULL,
    mois            TINYINT      NOT NULL,
    nom_mois        VARCHAR(15)  NOT NULL,
    annee_mois      CHAR(7)      NOT NULL,               -- 2025-01
    num_semaine     TINYINT      NOT NULL,
    jour_semaine    TINYINT      NOT NULL,               -- 1 = lundi
    nom_jour        VARCHAR(12)  NOT NULL,
    est_weekend     BIT          NOT NULL,
    est_ferie       BIT          NOT NULL,
    index_mois      INT          NOT NULL,               -- 0..17 pour tri continu
    saison_com      VARCHAR(20)  NOT NULL                -- saison commerciale
);

;WITH bornes AS (SELECT CAST('2025-01-01' AS DATE) AS d0, CAST('2026-12-31' AS DATE) AS d1),
 calendrier AS (
    SELECT d0 AS d FROM bornes
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM calendrier, bornes WHERE d < d1
)
INSERT INTO dwh.dim_date
SELECT
    CONVERT(INT, FORMAT(d, 'yyyyMMdd')),
    d,
    YEAR(d),
    DATEPART(QUARTER, d),
    MONTH(d),
    FORMAT(d, 'MMMM', 'fr-FR'),
    FORMAT(d, 'yyyy-MM'),
    DATEPART(ISO_WEEK, d),
    ((DATEPART(WEEKDAY, d) + @@DATEFIRST - 2) % 7) + 1,
    FORMAT(d, 'dddd', 'fr-FR'),
    CASE WHEN ((DATEPART(WEEKDAY, d) + @@DATEFIRST - 2) % 7) + 1 >= 6 THEN 1 ELSE 0 END,
    CASE WHEN FORMAT(d, 'MM-dd') IN ('01-01','05-01','05-08','07-14','08-15','11-01','11-11','12-25')
         THEN 1 ELSE 0 END,
    (YEAR(d) - 2025) * 12 + MONTH(d) - 1,
    CASE
        WHEN MONTH(d) = 12 OR (MONTH(d) = 11 AND DAY(d) >= 15) THEN 'Fetes'
        WHEN MONTH(d) IN (7, 8)                                THEN 'Ete'
        WHEN MONTH(d) = 9                                      THEN 'Rentree'
        WHEN MONTH(d) IN (1, 2)                                THEN 'Soldes hiver'
        WHEN MONTH(d) IN (3, 4, 5)                             THEN 'Printemps'
        ELSE 'Courant'
    END
FROM calendrier
OPTION (MAXRECURSION 1000);
GO

/* ---------------------------------------------------------------------------
   2.2 DIM_MAGASIN
--------------------------------------------------------------------------- */
DROP TABLE IF EXISTS dwh.dim_magasin;
SELECT
    magasin_id,
    nom_magasin,
    ville,
    region,
    format_magasin,
    surface_m2,
    date_ouverture,
    indice_trafic,
    CASE WHEN surface_m2 >= 2500 THEN 'Grande surface'
         WHEN surface_m2 >= 800  THEN 'Moyenne surface'
         ELSE 'Petite surface' END AS tranche_surface
INTO dwh.dim_magasin
FROM stg.magasin_brut;

ALTER TABLE dwh.dim_magasin ADD CONSTRAINT pk_dim_magasin PRIMARY KEY (magasin_id);
GO

/* ---------------------------------------------------------------------------
   2.3 DIM_PRODUIT
        On fige ici le prix tarif et le cout d'achat de reference.
        (Une gestion en SCD2 serait necessaire si les tarifs changeaient
         plusieurs fois sur la periode - hors perimetre, documente comme limite.)
--------------------------------------------------------------------------- */
DROP TABLE IF EXISTS dwh.dim_produit;
SELECT
    produit_id,
    libelle_produit,
    categorie,
    sous_categorie,
    marque,
    CASE WHEN marque LIKE 'MDD%' THEN 'MDD' ELSE 'Marque nationale' END AS type_marque,
    prix_vente_ht,
    cout_achat_ht,
    CAST((prix_vente_ht - cout_achat_ht) / NULLIF(prix_vente_ht, 0) AS DECIMAL(6,4)) AS taux_marge_tarif,
    profil_saison,
    CASE WHEN prix_vente_ht < 3  THEN '1 - Entree de gamme'
         WHEN prix_vente_ht < 10 THEN '2 - Coeur de gamme'
         WHEN prix_vente_ht < 25 THEN '3 - Superieur'
         ELSE '4 - Premium' END AS segment_prix
INTO dwh.dim_produit
FROM stg.produit_brut;

ALTER TABLE dwh.dim_produit ADD CONSTRAINT pk_dim_produit PRIMARY KEY (produit_id);
GO

/* ---------------------------------------------------------------------------
   2.4 FAIT_VENTES
        Grain : 1 ligne = 1 produit sur 1 ticket.
        Regle : on ne stocke QUE des additifs (quantite, ca, cout, marge).
        Les ratios (taux de marge, panier moyen) sont calcules en DAX, jamais
        stockes - sinon ils s'agregent faux.
--------------------------------------------------------------------------- */
DROP TABLE IF EXISTS dwh.fait_ventes;
SELECT
    v.ligne_id,
    v.ticket_id,
    CONVERT(INT, FORMAT(v.date_vente, 'yyyyMMdd')) AS date_key,
    v.magasin_id,
    v.produit_id,
    v.quantite,
    v.prix_unitaire_ht,
    v.taux_remise,
    v.ca_ht,
    v.cout_ht,
    v.marge_ht,
    v.flag_retour,
    v.flag_promo,
    CAST(v.prix_unitaire_ht * v.quantite AS DECIMAL(12,2)) AS ca_tarif_ht,   -- CA avant remise
    CAST(v.prix_unitaire_ht * v.quantite - v.ca_ht AS DECIMAL(12,2)) AS montant_remise
INTO dwh.fait_ventes
FROM stg.v_ventes_propre v;

ALTER TABLE dwh.fait_ventes ADD CONSTRAINT pk_fait_ventes PRIMARY KEY (ligne_id);
ALTER TABLE dwh.fait_ventes ADD CONSTRAINT fk_fv_date    FOREIGN KEY (date_key)   REFERENCES dwh.dim_date(date_key);
ALTER TABLE dwh.fait_ventes ADD CONSTRAINT fk_fv_magasin FOREIGN KEY (magasin_id) REFERENCES dwh.dim_magasin(magasin_id);
ALTER TABLE dwh.fait_ventes ADD CONSTRAINT fk_fv_produit FOREIGN KEY (produit_id) REFERENCES dwh.dim_produit(produit_id);

CREATE INDEX ix_fv_date    ON dwh.fait_ventes(date_key)   INCLUDE (ca_ht, marge_ht, quantite);
CREATE INDEX ix_fv_magasin ON dwh.fait_ventes(magasin_id) INCLUDE (ca_ht, marge_ht);
CREATE INDEX ix_fv_produit ON dwh.fait_ventes(produit_id) INCLUDE (ca_ht, marge_ht, quantite);
GO

/* ---------------------------------------------------------------------------
   2.5 Tests d'integrite du modele
--------------------------------------------------------------------------- */
SELECT 'faits_sans_date'    AS test, COUNT(*) AS ko FROM dwh.fait_ventes f
  LEFT JOIN dwh.dim_date d ON d.date_key = f.date_key WHERE d.date_key IS NULL
UNION ALL
SELECT 'marge_incoherente', COUNT(*) FROM dwh.fait_ventes
  WHERE ABS(marge_ht - (ca_ht - cout_ht)) > 0.01
UNION ALL
SELECT 'periode_hors_18m',  COUNT(*) FROM dwh.fait_ventes f
  JOIN dwh.dim_date d ON d.date_key = f.date_key
  WHERE d.[date] NOT BETWEEN '2025-01-01' AND '2026-06-30';
GO
