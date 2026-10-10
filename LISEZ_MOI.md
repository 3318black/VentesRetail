# Ouvrir le projet

Ce dossier est un projet Power BI au format **PBIP** : le modèle sémantique est décrit en texte (TMDL), ce qui le rend lisible, versionnable dans Git, et modifiable sans Power BI. Power BI Desktop l'ouvre nativement et permet de l'enregistrer ensuite en `.pbix`.

## Prérequis

Power BI Desktop, version de septembre 2023 ou plus récente. Si le format projet n'est pas actif : Fichier → Options → Fonctionnalités en préversion → cochez « Enregistrement au format de projet Power BI », puis redémarrez.

## En cinq étapes

**1. Décompressez le dossier** à un emplacement simple, par exemple `C:\ProjetRetail`. Évitez OneDrive synchronisé pendant la première ouverture, et évitez les chemins très longs.

**2. Vérifiez que les données sont bien là.** Le dossier `data` doit contenir `fait_ventes.csv`, `dim_magasin.csv` et `dim_produit.csv`.

**3. Ouvrez `VentesRetail.pbip`** par double-clic, ou depuis Power BI Desktop via Fichier → Ouvrir.

**4. Renseignez le chemin des données.** Le modèle expose un paramètre `CheminDonnees`. Allez dans Accueil → Transformer les données → Gérer les paramètres, et saisissez le chemin **absolu du dossier data, sans barre oblique finale** :

```
C:\ProjetRetail\VentesRetail\data
```

Puis Fermer et appliquer.

**5. Actualisez.** Le chargement des 418 000 lignes prend 30 à 60 secondes. À l'issue, une carte posée avec `CA HT` doit afficher **4 784 598 €**.

## Ce que contient le projet

| Élément | État |
|---|---|
| Modèle en étoile, 4 tables + 1 table de mesures | prêt |
| Table de dates générée en M et marquée comme table de dates | prêt |
| Colonnes calculées en Power Query (marge, flags, date_key, segments) | prêt |
| 3 relations 1-* à sens de filtre unique | prêt |
| 62 mesures DAX rangées en 9 dossiers d'affichage | prêt |
| Table de paramètre `param_Transfert` pour le simulateur de délistage | prêt |
| 4 pages de rapport, vides | à construire — voir `GUIDE_VISUELS.md` |

## Si quelque chose coince

**Le fichier `.pbip` ne s'ouvre pas.** Le format projet n'est probablement pas activé (voir Prérequis). Sur une version ancienne de Desktop, mettez à jour.

**Erreur de chemin au rafraîchissement.** Le paramètre `CheminDonnees` pointe ailleurs que le dossier réel. Le chemin doit être absolu et sans barre oblique finale.

**Les nombres se chargent mal (CA aberrant, colonnes en erreur).** Les CSV utilisent le point décimal. Chaque étape `Table.TransformColumnTypes` du projet passe la culture `en-US` en troisième argument : si vous modifiez une étape, conservez cet argument.

**Le rapport refuse de s'ouvrir alors que le modèle est correct.** Ce cas peut arriver selon la version de Desktop, car la coquille de rapport est volontairement minimale. Solution : supprimez le dossier `VentesRetail.Report`, puis créez un rapport neuf connecté au modèle (Accueil → Obtenir les données → Modèle sémantique Power BI, ou construisez directement dans le fichier ouvert). Le modèle et les 62 mesures, qui représentent l'essentiel du travail, restent intacts.

**Dernier recours.** Si le format PBIP pose problème dans votre environnement, rien n'est perdu : créez un `.pbix` vierge, chargez les trois CSV via Power Query, recréez les trois relations, et collez les mesures depuis `dax/mesures.dax`. Vous retombez sur le même modèle, au prix d'une heure de travail manuel.
