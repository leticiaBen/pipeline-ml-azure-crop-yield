# Pipeline de Machine Learning événementiel sur Azure

### Prédiction du rendement agricole

**Liticia Lina Benafla · Yacine Ben Jedidia · Mohamed Amine Essid · Nour Montacer · Hiba Bouchaala**

**ECE Paris — Systèmes distribués et IA**
Rapport de projet de synthèse — décembre 2026
Dépôt : github.com/leticiaBen/pipeline-ml-azure-crop-yield

---

## 1. Problématique

Un organisme agricole reçoit en continu des relevés de parcelles : un fichier par lot, déposé
plusieurs fois par jour par des sources qui ne se parlent pas entre elles. Chaque ligne décrit un
pays, une culture, une année, une pluviométrie, une quantité de pesticides et une température
moyenne. La question posée est simple à énoncer : **quel rendement attendre, en hectogrammes par
hectare ?**

Le problème n'est pas tant de prédire que de prédire *en continu, sans intervention humaine*. Un
notebook qui tourne sur un poste répond à la question une fois. Il ne répond pas à ce dont
l'organisme a besoin : que le dépôt d'un fichier suffise à déclencher le traitement, que les
fichiers mal formés soient écartés avec un motif plutôt que de faire tomber la chaîne, que le
résultat soit consultable sans ouvrir un terminal, et que l'ensemble tienne dans un budget
contraint.

Nous avons donc construit deux choses indissociables : un **modèle** de prédiction, et le
**pipeline événementiel** qui le met au travail.

### Les contraintes imposées

| Contrainte | Valeur |
|---|---|
| Compte | Azure for Students, sans carte bancaire |
| Budget | 25 $ maximum, objectif réaliste sous 5 $ |
| Secrets | Aucun secret dans le dépôt — pénalité de 2 points |
| Déploiement | Automatisé, sous approbation d'un relecteur |
| Taille du modèle | 100 Mo maximum |
| Latence d'inférence | 1 000 ms maximum |
| Image conteneur | 500 Mo maximum |

---

## 2. Le jeu de données

Nous avons utilisé le jeu de données public *crop-yield-prediction-dataset* publié sur Kaggle,
en **épinglant la version 7**. Cette précision n'est pas cosmétique : un jeu de données dont la
version flotte rend l'entraînement irreproductible, et les métriques du rapport invérifiables.

Le jeu croise quatre sources : les rendements agricoles de la FAO, la pluviométrie annuelle, les
quantités de pesticides et les températures moyennes. Après fusion, il reste **25 932 lignes**,
une fois **2 310 doublons** retirés. Les variables sont :

| Variable | Nature |
|---|---|
| `Area` | pays — catégorielle, 101 valeurs |
| `Item` | culture — catégorielle, 10 valeurs |
| `Year` | année — numérique |
| `average_rain_fall_mm_per_year` | pluviométrie annuelle en mm |
| `pesticides_tonnes` | pesticides en tonnes |
| `avg_temp` | température moyenne en °C |
| `hg/ha_yield` | **cible** — rendement en hg/ha |

### La découpe, et pourquoi elle est temporelle

Nous avons entraîné sur **1990-2009** (21 305 lignes) et testé sur **2010-2013** (4 627 lignes).

Une découpe aléatoire aurait été plus simple et aurait donné de meilleurs chiffres. Elle aurait
aussi été fausse : avec des années mélangées, le modèle apprend sur 2012 pour prédire 2011. Les
métriques auraient flatté un modèle incapable de tenir en production, où le futur n'est jamais
disponible. La découpe temporelle reproduit la situation réelle, et c'est à ce prix que les
chiffres de la section suivante veulent dire quelque chose.

---

## 3. Le modèle

### La démarche

Nous avons procédé en quatre temps.

**Premier temps : une baseline.** Avant tout modèle, nous avons calculé ce que donne une règle
sans apprentissage — prédire, pour chaque couple pays/culture, la moyenne observée pendant
l'entraînement. Sans ce point de comparaison, un R² de 0,94 ne signifie rien : il faut savoir ce
que la bêtise coûte avant de mesurer ce que l'intelligence rapporte.

**Deuxième temps : le choix de l'algorithme.** Nous avons comparé `RandomForestRegressor` et
`HistGradientBoostingRegressor`. La forêt aléatoire fait pousser des arbres indépendants et
moyenne leurs votes ; le gradient boosting construit les arbres l'un après l'autre, chacun
corrigeant les erreurs du précédent. Sur ce jeu, le second gagne sur trois plans : il est plus
précis, il s'entraîne plus vite parce qu'il travaille sur des histogrammes plutôt que sur les
valeurs brutes, et surtout **il produit un modèle de 0,53 Mo au lieu de plusieurs dizaines**. Sur
un plan de conteneur à zéro réplica, la taille du modèle est un temps de démarrage.

**Troisième temps : le traitement des variables.** Les deux variables catégorielles posent la
question de l'encodage. Un `OneHotEncoder` aurait créé 111 colonnes binaires. Nous avons retenu
un **encodage ordinal**, que `HistGradientBoostingRegressor` sait exploiter nativement via son
paramètre `categorical_features` : l'arbre traite la variable comme un ensemble de catégories et
teste des partitions, sans jamais supposer que « pays n° 42 » est plus grand que « pays n° 7 ».
On garde 6 colonnes au lieu de 111, sans perdre d'information.

**Quatrième temps : la cible.** Les rendements s'étalent de quelques centaines à plus de
500 000 hg/ha. Sans précaution, l'erreur d'entraînement est dominée par les pommes de terre et
le manioc, et les cultures à faible rendement sont ignorées. Nous avons enveloppé le modèle dans
un `TransformedTargetRegressor` qui apprend sur `log1p(y)` et renvoie `expm1` de la prédiction :
le modèle raisonne alors en écarts relatifs. L'expérience est consignée dans
`model/compare_cible.py` — la RMSE brute est légèrement meilleure sans transformation
(20 102 contre 23 118), mais le modèle en log **gagne sur 8 cultures sur 10 en erreur relative**.
Nous avons gardé le log, parce qu'une erreur de 20 % sur le sorgho compte autant qu'une erreur de
20 % sur la pomme de terre.

### Les résultats

| Métrique | Modèle | Baseline naïve | Gain |
|---|---|---|---|
| RMSE (hg/ha) | **23 118** | 61 468 | ÷ 2,7 |
| MAE (hg/ha) | **12 246** | 36 357 | ÷ 3,0 |
| R² | **0,941** | 0,584 | + 0,357 |

Le modèle explique 94 % de la variance du rendement sur des années qu'il n'a jamais vues, là où
la moyenne historique n'en explique que 58 %. L'erreur absolue moyenne est de 12 246 hg/ha, soit
environ 1,2 tonne par hectare — à rapporter à des rendements qui vont de 10 000 à 500 000 hg/ha
selon la culture.

### Les contraintes techniques, tenues

| Contrainte | Relevé | Limite |
|---|---|---|
| Taille du modèle sérialisé | 0,53 Mo | 100 Mo |
| Inférence médiane | 9,35 ms | 1 000 ms |
| Inférence à froid | 28,2 ms | 1 000 ms |
| Chargement du modèle | 11,1 ms | — |

L'entraînement est reproductible : graine fixée à 42, version du jeu de données épinglée,
versions des bibliothèques figées dans `model/requirements.txt`. Le modèle est versionné dans le
dépôt sous `model/model-1.0.0.joblib`, et cette version est renvoyée par l'API à chaque
prédiction ainsi que dans chaque résultat écrit.

---

## 4. L'architecture

Le principe tient en une phrase : **rien n'appelle l'API directement**. Le dépôt d'un fichier est
le seul déclencheur, et tout le reste en découle.

```
Blob input/  --BlobCreated-->  Event Grid  --filtré-->  dispatcher
                                                            |
                              valide ?  --non-->  Blob rejected/ + motif
                                 |oui
                                 v
                          Storage Queue  --déclenche-->  worker
                                                           |
                                        /predict  -->  API ML (Container Apps)
                                                           |
                            Blob output/ (résultat)  <-----+-----> Cosmos DB (métadonnées)
                                                                        |
                                                              recent --> Tableau de bord ($web)
```

Après **cinq tentatives** infructueuses, le message bascule automatiquement dans une file poison
qui joue le rôle de file de lettres mortes. Le code ne l'écrit jamais : c'est le runtime Azure
Functions qui l'alimente.

### Les trois fonctions

| Fonction | Déclencheur | Rôle |
|---|---|---|
| `dispatcher` | Event Grid | valide extension, taille et schéma ; met en file ou rejette avec motif |
| `worker` | File d'attente | appelle l'API, écrit le résultat et les métadonnées ; idempotent |
| `recent` | HTTP | sert les 20 dernières inférences au tableau de bord |

Le worker est **idempotent** : il calcule une clé à partir du nom du blob et de son ETag
(`sha256(nom|etag)` tronqué), et l'écriture dans Cosmos DB est un `upsert` sur cette clé. Un
message livré deux fois — ce que la file garantit comme possible — ne produit pas deux lignes.

---

## 5. La démarche sur Azure

### Le choix de la région

Trois contraintes se croisent. L'abonnement impose cinq régions autorisées : `francecentral`,
`denmarkeast`, `norwayeast`, `polandcentral`, `austriaeast`. Le plan Flex Consumption des
Functions n'est pas disponible partout : `az functionapp list-flexconsumption-locations` élimine
`denmarkeast`. Reste la latence et la cohérence avec un cas d'usage européen. Nous avons retenu
**`francecentral`**, et tout le projet y vit dans un groupe unique, `rg-projet-cropyield`,
étiqueté `projet=dscc` et `equipe=cropyield`.

### Les ressources

Treize ressources, créées par des scripts `az` commentés et rejouables, dans `infra/` :

| Ressource | Nom | Rôle |
|---|---|---|
| Compte de stockage | `stcropyieldpipe` | conteneurs, files d'attente, site statique `$web` |
| Container Apps | `api-cropyield` | API d'inférence, 0 à 2 réplicas |
| Function App | `func-cropyield` | les trois fonctions, plan Flex Consumption |
| Cosmos DB | `cosmos-cropyield` | métadonnées, Free Tier |
| Application Insights | `appi-cropyield` | traces, métriques, alerte |
| Log Analytics | `log-cropyield` | espace de travail |
| Identité managée | `id-github-cropyield` | authentification de GitHub, sans secret |

Les cinq scripts se lisent dans l'ordre : socle, API, rôles, fonctions, Event Grid. Chacun est
commenté ligne à ligne, et aucun ne contient de secret.

### Le chemin d'un fichier, mesuré

Nous avons rejoué la chaîne complète le 2 décembre :

| Chemin | Délai | Ce qui se passe |
|---|---|---|
| Dépôt valide, chaîne froide | **85 s** | les fonctions et l'API redémarrent depuis zéro réplica |
| Dépôt valide, chaîne chaude | **6 s** | traitement seul |
| Dépôt invalide | **4 s** | validation seule, le modèle n'est pas appelé |

Le fichier valide produit un résultat complet dans `output/` : 25 lignes, aucune erreur, 370,6 ms
de traitement, et pour chaque ligne la valeur réelle, la valeur prédite et le temps d'inférence.
Le fichier invalide est déplacé dans `rejected/` accompagné d'un fichier frère qui dit pourquoi :
`"motif": "colonnes manquantes: avg_temp"`. Rien n'est perdu, rien n'échoue en silence.

**L'écart entre 6 et 85 secondes est le résultat le plus instructif du projet.** Ce n'est pas une
lenteur subie mais le prix d'un choix : l'API redescend à zéro réplica entre deux appels et les
fonctions sont sur un plan de consommation. C'est précisément ce qui ramène la facture à
0,05 €. Un plan toujours allumé supprimerait l'attente et multiplierait le coût par un facteur
que le budget de 25 $ ne permettait pas d'absorber.

---

## 6. L'observabilité

L'API et les fonctions émettent vers Application Insights via la distribution **Azure Monitor
OpenTelemetry**. Deux métriques personnalisées sont publiées :

- `inferences_total` — un compteur, 80 inférences servies au moment du relevé ;
- `model_latency_ms` — un histogramme de la latence du modèle seul, hors réseau.

Trois requêtes KQL, documentées dans `docs/kql.md` avec leurs captures :

**Les inférences par heure.** Le compteur monte par paliers : 1, puis 2, puis 26, puis 51 sur
l'heure de 14 h.

**Les fichiers les plus lents.** Les traces du worker sont découpées avec `parse` pour en
extraire le fichier, le nombre de lignes et la durée : `batch_002.csv` 509 ms, `batch_003.csv`
434 ms, `batch_004.csv` 391 ms, pour 25 lignes chacun.

**Les codes de réponse.** 1 053 appels à `/health` par les sondes, 28 prédictions acceptées, et
**14 refusées en 422** — la validation Pydantic rejette la requête avant qu'elle n'atteigne le
modèle, et cela se lit dans les chiffres.

Une **règle d'alerte**, `alerte-erreurs-pipeline`, surveille les erreurs remontées par
l'instance. Elle s'est déclenchée **en direct le 30 novembre à 10:17**, dans les minutes qui ont
suivi le dépôt délibéré d'un fichier illisible. La capture est dans `docs/captures/`.

---

## 7. Intégration et déploiement continus

### La chaîne d'intégration

`ci.yml` enchaîne deux travaux. Le premier passe `ruff` sur `api/` et `model/`, puis les tests :
**12 tests** pour l'API, **17 tests** pour les fonctions. Le second construit l'image, puis la
vérifie avant toute publication — taille sous 500 Mo mesurée sur le système de fichiers du
conteneur, exécution en utilisateur non privilégié, présence des étiquettes OCI, et tests de
fumée sur le conteneur démarré. L'image n'est poussée sur GHCR qu'après ces contrôles.

L'image est passée de **816 Mo à 387 Mo** : construction multi-étapes, `strip` des binaires,
suppression des dossiers de tests, de `pip` et de `setuptools`, installation sans bytecode.

### La chaîne de déploiement

`deploy.yml` se déclenche sur la réussite de la CI, et comporte deux travaux.

Le premier, **« Faut-il déployer ? »**, tranche en une dizaine de secondes : il compare les
fichiers modifiés à une liste de chemins (`api/`, `model/`, `functions/`, le workflow lui-même)
en excluant les `*.md`. Un commit qui ne touche que la documentation n'ouvre aucun déploiement et
ne dérange aucun relecteur. C'est une correction apportée en cours de projet, après que des
commits de documentation eurent déclenché des demandes d'approbation inutiles.

Le second met l'API à jour, mais seulement après **approbation d'un relecteur autre que l'auteur
du commit**. Le dernier déploiement, `Deploy #16`, a réussi en 6 min 49 s.

### La sécurité

Aucun secret n'existe dans le dépôt, et c'est vérifiable puisqu'il est public.

GitHub s'authentifie auprès d'Azure par **identité managée fédérée (OIDC)** : aucun mot de passe,
aucune clé d'abonnement, aucun service principal, aucun secret Azure stocké dans GitHub. Le jeton
est émis à la demande pour la durée du travail. L'identité ne porte que les rôles nécessaires sur
le seul groupe de ressources du projet.

La seule chaîne de connexion du projet, celle d'Application Insights, est un **secret Container
Apps** référencé par `secretref` dans la configuration de l'application. Elle n'apparaît ni dans
le dépôt, ni dans les journaux de déploiement.

L'environnement `production` de GitHub exige l'approbation d'un relecteur, interdit
l'auto-approbation (`prevent_self_review`) et désactive le contournement administrateur.

---

## 8. Les coûts

| | Montant |
|---|---|
| Estimation initiale | ≈ 3 $ sur 15 jours |
| Coût réel relevé | **0,05 €** |
| Prévision de fin de mois | 0,06 € |
| Budget fixé | 25 € avec alertes |

Répartition : Container Apps 0,02 €, Azure Monitor 0,02 €, le stockage le reste. L'écart avec
l'estimation initiale s'explique par le zéro réplica, qui s'est révélé plus efficace que prévu —
l'API ne tourne littéralement pas entre deux dépôts.

Un budget de 25 € avec alertes à 50, 80 et 100 % est en place sur le groupe de ressources.
Le rapport détaillé est dans `docs/rapport-couts.md`.

---

## 9. Les difficultés rencontrées

Onze restrictions et pièges sont documentés dans le tableau de la section 8 du README. Quatre
méritent d'être détaillés, parce qu'ils ont coûté le plus de temps et qu'ils sont instructifs.

### Le sujet OIDC est devenu immuable

Le déploiement échouait à l'authentification :

```
AADSTS700213: No matching federated identity record found for presented assertion subject
'repo:leticiaBen@93777455/pipeline-ml-azure-crop-yield@1469854412:environment:production'
```

GitHub présente désormais un sujet contenant les **identifiants numériques** du compte et du
dépôt, et non plus seulement leurs noms. La forme donnée par l'énoncé,
`repo:<compte>/<depot>:environment:production`, ne correspond plus à ce qui est réellement
envoyé. Nous avons créé une seconde identification fédérée avec le sujet exact lu dans le message
d'erreur ; les deux coexistent.

### Un message qui disparaît sans laisser de trace

Les messages atteignaient `maxDequeueCount` en six secondes et basculaient en file poison, **sans
aucune trace du worker** dans les journaux. L'absence de trace était elle-même l'indice : le
déclencheur Azure Functions attend du **Base64**, alors que le SDK `azure-storage-queue` n'encode
rien par défaut. La liaison échouait donc avant d'atteindre le code utilisateur. Corrigé en
posant `TextBase64EncodePolicy` et `TextBase64DecodePolicy` sur le client de file.

### Un nom de paramètre qui casse trois fonctions

Un déploiement annoncé comme réussi, et pourtant `0 functions loaded`. Le décorateur `@app.route`
n'accepte pas de paramètre `arg_name`, contrairement aux déclencheurs Event Grid et file : le
paramètre **doit** s'appeler `req`. Et cette seule erreur fait échouer l'indexation des **trois**
fonctions à la fois. La cause n'était visible que dans Application Insights, sous la forme d'un
`FunctionLoadError`.

### Les étiquettes de coût ne se propagent pas

L'énoncé demande une capture de Cost Analysis filtrée sur l'étiquette `projet=dscc`. Le filtre
renvoie « Aucun élément trouvé » : Azure ne propage pas les étiquettes d'un groupe de ressources
vers les enregistrements de coût, qui portent les étiquettes des ressources elles-mêmes au moment
de la consommation. Nous avons documenté la limitation plutôt que de la contourner, et fourni la
capture filtrée sur le groupe de ressources, dont le périmètre est identique.

---

## 10. Conclusion et perspectives

### Ce que le projet a produit

Un modèle qui divise par 2,7 l'erreur d'une baseline raisonnable, servi par une API conteneurisée
de 387 Mo qui répond en 9 ms médianes. Un pipeline où le dépôt d'un fichier suffit à déclencher
la prédiction, où les fichiers mal formés sont écartés en 4 secondes avec un motif lisible, et où
rien ne disparaît en silence. Une chaîne de déploiement sans aucun secret, sous approbation
humaine. Le tout pour **0,05 €**, soit 0,2 % de l'enveloppe autorisée.

### Ce que nous en retenons

**Un pipeline événementiel se débogue par ses traces, pas par son code.** Les trois pannes les
plus coûteuses n'étaient visibles que dans Application Insights, et deux d'entre elles se
manifestaient par une *absence* de trace. Lire le code n'aurait jamais suffi.

**La documentation d'un fournisseur vieillit plus vite que son API.** Le format du sujet OIDC
donné par l'énoncé était déjà obsolète au moment de l'utiliser. Le message d'erreur était plus
fiable que la documentation.

**Le coût est un choix d'architecture, pas une contrainte subie.** Le zéro réplica tient la
facture à 0,05 € et coûte 85 secondes sur le premier dépôt. Savoir nommer cet arbitrage vaut
mieux que de subir l'un ou l'autre.

### Ce que nous approfondirions

1. **Un environnement de staging** promu en production après approbation, plutôt qu'un
   déploiement direct — c'est le bonus de l'énoncé que nous n'avons pas eu le temps de prendre.
2. **Le suivi de la dérive du modèle.** L'écart moyen de 9,7 % entre prédiction et relevé réel
   est aujourd'hui affiché sur le tableau de bord, mais il n'est ni suivi dans le temps ni
   alerté. Un modèle entraîné sur 1990-2009 se dégradera.
3. **Un maintien en chaleur minimal**, chiffré avant d'être adopté, pour décider des
   85 secondes à froid en connaissance du surcoût plutôt que par défaut.
4. **Des tests de bout en bout dans la CI**, avec Azurite, pour couvrir le chemin Event Grid →
   file → worker sans rien déployer sur Azure.

---

## Annexe — Contenu du dépôt

| Dossier | Contenu |
|---|---|
| `model/` | entraînement, comparaison des cibles, modèle versionné, métriques |
| `api/` | API FastAPI, Dockerfile multi-étapes, 12 tests |
| `functions/` | les trois fonctions, `host.json`, 17 tests |
| `web/` | tableau de bord statique |
| `infra/` | cinq scripts `az` commentés |
| `.github/workflows/` | `ci.yml`, `deploy.yml` |
| `docs/` | schéma d'architecture, captures, rapport de coûts, journal de temps, vidéos |
