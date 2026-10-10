/* =============================================================================
   PROJET : Analyse des ventes retail - 18 mois
   ETAPE 1 : Staging et nettoyage
   SGBD    : SQL Server (T-SQL). Notes d'adaptation PostgreSQL en fin de fichier.
   ========================================================================== */

IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');
IF SCHEMA_ID('dwh') IS NULL EXEC('CREATE SCHEMA dwh');
GO

/* ---------------------------------------------------------------------------
   1.1 Tables de staging : typage permissif, on ingere tel quel
--------------------------------------------------------------------------- */
DROP TABLE IF EXISTS stg.ventes_brut;
CREATE TABLE stg.ventes_brut (
    ligne_id          BIGINT,
    ticket_id         VARCHAR(20),
    date_vente        VARCHAR(20),
    magasin_id        VARCHAR(10),
    produit_id        VARCHAR(20),
    quantite          INT,
    prix_unitaire_ht  DECIMAL(10,2) NULL,
    taux_remise       DECIMAL(5,3),
    ca_ht             DECIMAL(12,2),
    cout_ht           DECIMAL(12,2)
);

DROP TABLE IF EXISTS stg.magasin_brut;
CREATE TABLE stg.magasin_brut (
    magasin_id      VARCHAR(10),
    nom_magasin     VARCHAR(80),
    ville           VARCHAR(60),
    region          VARCHAR(60),
    format_magasin  VARCHAR(30),
    surface_m2      INT,
    date_ouverture  DATE,
    indice_trafic   DECIMAL(5,2)
);

DROP TABLE IF EXISTS stg.produit_brut;
CREATE TABLE stg.produit_brut (
    produit_id      VARCHAR(20),
    libelle_produit VARCHAR(120),
    categorie       VARCHAR(50),
    sous_categorie  VARCHAR(50),
    marque          VARCHAR(50),
    prix_vente_ht   DECIMAL(10,2),
    cout_achat_ht   DECIMAL(10,4),
    profil_saison   VARCHAR(20)
);

/* Chargement (adapter le chemin). En production : Data Factory / SSIS / dbt. */
BULK INSERT stg.ventes_brut   FROM 'C:\data\fait_ventes.csv'  WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='0x0a', CODEPAGE='65001');
BULK INSERT stg.magasin_brut  FROM 'C:\data\dim_magasin.csv'  WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='0x0a', CODEPAGE='65001');
BULK INSERT stg.produit_brut  FROM 'C:\data\dim_produit.csv'  WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='0x0a', CODEPAGE='65001');
GO

/* ---------------------------------------------------------------------------
   1.2 Controles qualite AVANT nettoyage (a documenter dans le rapport)
--------------------------------------------------------------------------- */
SELECT 'lignes_total'          AS controle, COUNT(*) AS valeur FROM stg.ventes_brut
UNION ALL SELECT 'prix_manquant',     COUNT(*) FROM stg.ventes_brut WHERE prix_unitaire_ht IS NULL
UNION ALL SELECT 'magasin_casse_ko',  COUNT(*) FROM stg.ventes_brut WHERE magasin_id <> UPPER(magasin_id)
UNION ALL SELECT 'lignes_retour',     COUNT(*) FROM stg.ventes_brut WHERE quantite < 0
UNION ALL SELECT 'orphelins_produit', COUNT(*) FROM stg.ventes_brut v
          LEFT JOIN stg.produit_brut p ON p.produit_id = v.produit_id WHERE p.produit_id IS NULL
UNION ALL SELECT 'orphelins_magasin', COUNT(*) FROM stg.ventes_brut v
          LEFT JOIN stg.magasin_brut m ON m.magasin_id = UPPER(v.magasin_id) WHERE m.magasin_id IS NULL
UNION ALL SELECT 'doublons_ligne_id', COUNT(*) FROM (
          SELECT ligne_id FROM stg.ventes_brut GROUP BY ligne_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'marge_negative_ht', COUNT(*) FROM stg.ventes_brut WHERE ca_ht - cout_ht < 0 AND quantite > 0;
GO

/* ---------------------------------------------------------------------------
   1.3 Vue de nettoyage
   Regles appliquees :
     - normalisation de la casse des identifiants magasin
     - prix unitaire manquant -> prix tarif de la fiche produit (fallback)
     - deduplication sur ligne_id (garde la premiere occurrence)
     - separation explicite ventes / retours via un flag, PAS de suppression
       (les retours doivent rester dans le CA net)
     - rejet des lignes orphelines vers une table de quarantaine
--------------------------------------------------------------------------- */
DROP VIEW IF EXISTS stg.v_ventes_propre;
GO
CREATE VIEW stg.v_ventes_propre AS
WITH dedup AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY ligne_id ORDER BY ticket_id) AS rn
    FROM stg.ventes_brut
)
SELECT
    d.ligne_id,
    d.ticket_id,
    CAST(d.date_vente AS DATE)                       AS date_vente,
    UPPER(LTRIM(RTRIM(d.magasin_id)))                AS magasin_id,
    d.produit_id,
    d.quantite,
    COALESCE(d.prix_unitaire_ht, p.prix_vente_ht)    AS prix_unitaire_ht,
    d.taux_remise,
    d.ca_ht,
    d.cout_ht,
    d.ca_ht - d.cout_ht                              AS marge_ht,
    CASE WHEN d.quantite < 0 THEN 1 ELSE 0 END       AS flag_retour,
    CASE WHEN d.taux_remise > 0 THEN 1 ELSE 0 END    AS flag_promo
FROM dedup d
JOIN stg.produit_brut p ON p.produit_id = d.produit_id
JOIN stg.magasin_brut m ON m.magasin_id = UPPER(LTRIM(RTRIM(d.magasin_id)))
WHERE d.rn = 1;
GO

/* Quarantaine : tout ce qui ne passe pas les jointures referentielles */
DROP TABLE IF EXISTS stg.rejets;
SELECT v.*, 'orphelin_referentiel' AS motif_rejet
INTO stg.rejets
FROM stg.ventes_brut v
LEFT JOIN stg.produit_brut p ON p.produit_id = v.produit_id
LEFT JOIN stg.magasin_brut m ON m.magasin_id = UPPER(v.magasin_id)
WHERE p.produit_id IS NULL OR m.magasin_id IS NULL;
GO

/* ---------------------------------------------------------------------------
   1.4 Reconciliation : le total apres nettoyage doit etre tracable
--------------------------------------------------------------------------- */
SELECT
    (SELECT COUNT(*)      FROM stg.ventes_brut)      AS lignes_brutes,
    (SELECT COUNT(*)      FROM stg.v_ventes_propre)  AS lignes_propres,
    (SELECT COUNT(*)      FROM stg.rejets)           AS lignes_rejetees,
    (SELECT SUM(ca_ht)    FROM stg.ventes_brut)      AS ca_brut,
    (SELECT SUM(ca_ht)    FROM stg.v_ventes_propre)  AS ca_propre;
GO

/* =============================================================================
   ADAPTATION POSTGRESQL
   - BULK INSERT            -> COPY stg.ventes_brut FROM '...' CSV HEADER
   - IF SCHEMA_ID(...) IS NULL EXEC(...) -> CREATE SCHEMA IF NOT EXISTS
   - DROP VIEW IF EXISTS / GO -> retirer les GO
   - UPPER(LTRIM(RTRIM(x))) -> UPPER(BTRIM(x))
   ========================================================================== */
