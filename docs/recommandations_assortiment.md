# Trois recommandations d'assortiment issues de l'analyse

Période analysée : janvier 2025 – juin 2026 (18 mois), 16 magasins, 437 références, 418 000 lignes de ticket, 4,78 M€ HT de chiffre d'affaires, 24,2 % de taux de marge brute.

Les impacts sont exprimés **en points de taux de marge réseau** plutôt qu'en euros absolus : le jeu de données est un échantillon de tickets, donc les montants ne sont pas transposables tels quels, mais les ratios le sont.

---

## Constats préalables

| Constat | Chiffre | Source |
|---|---|---|
| Concentration saisonnière | décembre = 12,6 % du CA annuel, indice 151 contre 82 en août | `v_saisonnalite` |
| Écart de marge entre catégories | Textile 35,5 % contre Entretien 15,3 % | `dim_produit` × faits |
| Queue de gamme | 17,2 % des références font 4,3 % du CA et 3,3 % de la marge | `v_matrice_assortiment` |
| Écart marque | marque nationale A = 27,2 % du CA à 17,1 % de marge ; MDD = 23,2 % du CA à 28,7 % | agrégat marque |
| Promotion | taux de marge 6,8 % en promo contre 26,5 % hors promo, négatif sur Boissons, Frais et Entretien | `v_efficacite_promo` |
| Effet taille trompeur | le magasin n° 1 en CA n'est que 8ᵉ en CA/m² | `v_classement_magasins` |

---

## Recommandation 1 — Rationaliser la queue de gamme, sous condition de report

**Ce que montrent les données.** La matrice rotation × taux de marge isole 75 références (17,2 % du portefeuille) qui cumulent une rotation inférieure à la médiane du réseau (2,53 unités/mois/magasin) et un taux de marge inférieur à 23,2 %. Ces références pèsent 4,3 % du CA et 3,3 % de la marge, avec un taux de marge moyen de 18,4 %. Elles se concentrent sur Boissons (26 références) et Entretien (15).

**Ce que les données ne disent pas, et c'est le point important.** Un délistage ne crée de la valeur que si la demande se reporte sur les références conservées. Le seuil de bascule est de **59 % de report minimum** : en dessous, l'opération détruit de la marge. Il rapporte la marge actuelle des 75 références à leur CA multiplié par le taux de marge des références du quadrant D, supposées capter le report. À 70 % de report, l'opération libère 7 366 € de marge sur 18 mois (environ +0,15 point de marge réseau) ; à 80 %, environ 13 800 € (+0,3 point). La mesure DAX `Seuil de transfert rentable %` affiche ce seuil directement dans le rapport, et le curseur `param_Transfert` de la page « Méthode et limites » permet de faire varier l'hypothèse.

**Recommandation opérationnelle.** Ne pas délister les 75 références d'un bloc. Procéder par vague sur les sous-catégories offrant au moins six alternatives dans le même segment de prix — condition de report élevé —, en commençant par Boissons et Entretien. Mesurer le report réel sur deux mois dans quatre magasins pilotes avant de généraliser. Le gain principal attendu n'est pas la marge directe mais la libération de linéaire et la réduction du stock immobilisé, qu'il faudra chiffrer avec les données de stock, absentes du périmètre actuel.

---

## Recommandation 2 — Rééquilibrer le linéaire vers la MDD sur les catégories à faible marge

**Ce que montrent les données.** La marque nationale A représente 27,2 % du chiffre d'affaires pour un taux de marge de 17,1 %, très en deçà de la moyenne réseau de 24,2 %. Les deux gammes de marque de distributeur affichent respectivement 28,2 % (MDD Éco) et 29,7 % (MDD Premium) pour 23,2 % du CA cumulé. L'écart de 11,6 points de taux de marge n'est pas un artefact de mix catégoriel : il persiste catégorie par catégorie.

**Chiffrage.** Un basculement de 20 % du volume de la marque nationale A vers les gammes MDD, en intégrant une érosion de prix de 8 % liée au positionnement MDD, apporte **+0,51 point de taux de marge réseau**. Trois scénarios sont modélisés dans le rapport : 15 % (+0,38 pt), 20 % (+0,51 pt), 25 % (+0,64 pt).

**Recommandation opérationnelle.** Cibler en priorité les catégories où la marque nationale A domine tout en affichant un taux de marge sous la moyenne — Boissons et Entretien en tête. Concrètement : réduire d'un facing la marque nationale A au profit de la MDD Premium sur les sous-catégories où l'écart de prix consommateur est inférieur à 15 %, seuil au-delà duquel le risque de fuite client devient réel. Cette recommandation suppose une élasticité que le jeu de données ne permet pas de mesurer : un test A/B sur un groupe de magasins est un préalable, pas une option.

---

## Recommandation 3 — Passer d'un assortiment uniforme à un assortiment saisonnier et localisé

**Ce que montrent les données — volet saisonnier.** Décembre concentre 12,6 % du CA annuel avec un indice de 151, et un taux de marge de 26,7 % contre 24,2 % en moyenne : c'est le mois le plus rentable, pas seulement le plus gros. Le pic est très concentré : Textile (indice 198), Hygiène & Beauté (188), Boissons (169), Épicerie sucrée (153). À l'inverse, Frais et Épicerie salée restent quasi plats toute l'année (indices 88 à 114). Août est le point bas à 82.

**Ce que montrent les données — volet local.** Les écarts de mix magasin contre réseau atteignent 8 à 12 points sur certaines paires magasin × catégorie. Un hypermarché réalise 7,9 points de CA de plus que le réseau en Textile ; un magasin de proximité est en retrait de 6,1 points sur la même catégorie. Ces écarts sont stables sur les 18 mois, ce qui écarte l'hypothèse d'un accident conjoncturel.

**Recommandation opérationnelle.** Construire deux niveaux d'assortiment au lieu d'un seul :
1. **Un socle national permanent** sur Frais et Épicerie salée, catégories sans saisonnalité marquée — aucune raison d'y faire varier l'assortiment.
2. **Un module saisonnier déployé de mi-novembre à fin décembre** sur Textile, Hygiène & Beauté et Boissons, qui représentent ensemble près de 52 % du CA de décembre. Le déploiement doit être modulé par magasin selon l'écart de mix constaté, et non uniformément.

Sur le volet local, la prudence s'impose : un écart de mix peut refléter une demande locale réelle autant qu'une erreur d'assortiment. Le protocole recommandé est de traiter les sous-représentations comme des **hypothèses à tester** sur un trimestre, pas comme des corrections à appliquer. Sans données de zone de chalandise, l'analyse seule ne permet pas de trancher.

---

## Recommandation complémentaire — arbitrer la mécanique promotionnelle

Hors périmètre strict de l'assortiment, mais le levier est le plus important identifié : le taux de marge tombe de 26,5 % à 6,8 % sur les lignes en promotion, et devient **négatif sur Boissons, Frais et Entretien**. Ces trois catégories concentrent l'investissement promotionnel le moins rentable du réseau. Le sujet mérite une analyse dédiée croisant élasticité et effet de trafic, que les données de ticket seules ne permettent pas de mener.

---

## Limites méthodologiques assumées

- **Profondeur d'historique.** Dix-huit mois ne donnent qu'un seul décembre. L'indice saisonnier de fin d'année repose sur une observation unique : il est indicatif, pas confirmé. La comparaison annuelle n'est possible que sur janvier–juin.
- **Absence de données de stock et de rupture.** Une rotation faible peut traduire une rupture chronique plutôt qu'un désintérêt client. Sans les données de stock, les deux cas sont indiscernables, ce qui affecte directement la recommandation 1.
- **Absence de mesure d'élasticité.** Les scénarios de basculement MDD et de délistage reposent sur des hypothèses de report paramétrables, pas sur des élasticités mesurées.
- **Pas de données de fréquentation.** Le panier moyen est calculé sur les tickets, pas sur les visiteurs : le taux de transformation reste hors de portée.
- **Effet de mix non isolé.** L'évolution du taux de marge sur les six mois comparables mêle effet prix, effet mix et effet promotionnel. Une décomposition complète exigerait les tarifs d'achat historiques en séries, absents du modèle actuel.
