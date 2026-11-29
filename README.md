# Pipeline de Machine Learning événementiel sur Azure

**Prédiction du rendement agricole** à partir de la pluviométrie, de la température et de l'usage de pesticides.

ECE Paris — *Systèmes distribués et IA*, groupe Intelligence artificielle — Projet de synthèse 2026–2027.

Un fichier CSV déposé dans Blob Storage est validé, mis en file d'attente, envoyé à une API de ML
conteneurisée, puis son résultat est stocké et affiché dans un tableau de bord. L'ensemble est
supervisé, déployé automatiquement depuis GitHub et reste sous les 25 $ de budget.

---

## 1. Architecture

<!-- À compléter : schéma d'architecture (docs/architecture.png) -->

```
Blob input/ → Event Grid → Function dispatcher → Storage Queue ─┐
                                 │ (invalide)                   │ (+ file -poison)
                                 ↓                              ↓
                          Blob rejected/                 Function worker
                                                                │
                                           ┌────────────────────┼────────────────────┐
                                           ↓                    ↓                    ↓
                                  API ML (Container Apps)  Blob output/        Cosmos DB
                                     POST /predict                                   │
                                                                                      ↓
                                                        Function HTTP /api/recent → Dashboard ($web)
```

Transverse : Application Insights (OpenTelemetry), GitHub Actions (CI/CD), identité managée, budget et alertes.

| # | Service | Rôle |
|---|---|---|
| 1 | Blob Storage | Conteneurs `input/`, `output/`, `rejected/`, `models/`, versionnage activé |
| 2 | Event Grid + `dispatcher` | Réagit à `Microsoft.Storage.BlobCreated` sur `input/`, valide ou rejette |
| 3 | Storage Queue | `inference-requests` ; 5 tentatives puis `inference-requests-poison` |
| 4 | Function `worker` | Consomme la file, appelle l'API, écrit le résultat, émet les métriques |
| 5 | API ML | FastAPI conteneurisée sur Container Apps, 0 à 2 réplicas |
| 6 | Blob `output/` | Résultat JSON complet de chaque inférence |
| 7 | Cosmos DB | Métadonnées : fichier, prédiction, version du modèle, durée |
| 8 | Tableau de bord | Page statique `$web` + Chart.js, Function HTTP `/api/recent` |

> Les trois fonctions (`dispatcher`, `worker`, `recent`) vivent dans **une seule Function App**
> Python 3.12 (modèle v2, `functions/function_app.py`) : sur le plan Flex Consumption, un plan ne
> contient qu'une seule application.

## 2. Région Azure : choix et justification

**Région retenue : `francecentral`.** Abonnement d'intégration : Azure for Students de
[@leticiaBen](https://github.com/leticiaBen), tenant Groupe INSEEC (POCE). C'est ce crédit qui
porte l'enveloppe de 25 $.

### Démarche

La politique de l'abonnement n'autorise que 5 régions (`Allowed resource deployment regions`) :

```
francecentral · denmarkeast · norwayeast · polandcentral · austriaeast
```

Chacune a été confrontée aux trois services dont le projet dépend :

| Région | Flex Consumption | Container Apps | Cosmos DB | Verdict |
|---|---|---|---|---|
| **francecentral** | oui | oui | oui | **retenue** |
| denmarkeast | **non** | non | oui | éliminée |
| norwayeast | oui | oui | oui | repli 1 |
| polandcentral | oui | oui | oui | repli 2 |
| austriaeast | oui | oui | oui | repli 3 |

`denmarkeast` est écartée faute de Flex Consumption, que l'énoncé impose pour la Function App.

### Pourquoi `francecentral` parmi les quatre restantes

**Le coût.** Prix relevés sur l'API publique des tarifs Azure, en euros :

| Poste | francecentral | norwayeast | polandcentral | austriaeast |
|---|---|---|---|---|
| Stockage Hot LRS (Go/mois) | **0,0172** | 0,0194 | 0,0176 | 0,0176 |
| Ingestion de logs (Go) | **0,5611** | 0,6419 | 0,5835 | 0,5835 |
| Container Apps vCPU + mémoire | 0,00 | 0,00 | 0,00 | 0,00 |
| Container Apps requêtes (par million) | 0,3591 | 0,3591 | 0,3591 | 0,3591 |

`francecentral` est la moins chère sur les deux seuls postes qui peuvent être facturés ici. Le
stockage Cosmos DB y est en revanche le plus cher des quatre (0,2805 contre 0,2244 €/Go/mois en
`austriaeast`), mais le Free Tier offre 25 Go à vie et le projet n'en stockera que quelques
mégaoctets : ce tarif ne sera jamais appliqué. Les écarts restent de l'ordre du centime sur
15 jours — la région ne détermine pas le budget.

**La disponibilité.** C'est la plus mature des quatre, donc la moins susceptible de refuser une
création pour cause de capacité, ce que l'énoncé signale comme l'échec le plus fréquent sur
Cosmos DB. Les trois autres sont des régions récentes.

**La preuve empirique.** L'abonnement y héberge déjà trois groupes de ressources déployés avec
succès, ce qui démontre que la région fonctionne réellement sur ce compte — là où les autres
n'auraient été qu'un pari. La création de Cosmos DB a d'ailleurs abouti en 1 min 37 sans aucun
refus de capacité.

**La latence** depuis Paris, accessoire mais utile pour la démonstration en direct.

## 3. Jeu de données et modèle

**Crop Yield Prediction Dataset** — [Kaggle, auteur `patelris`](https://www.kaggle.com/datasets/patelris/crop-yield-prediction-dataset),
**version 7 épinglée** dans le script d'entraînement. Construit à partir de données **FAO**
(production et rendements) et **Banque mondiale** (climat).

- **Licence** : [World Bank Dataset Terms of Use](https://www.worldbank.org/en/about/legal/terms-of-use-for-datasets)
- **Volume** : 1,5 Mo pour `yield_df.csv`, très loin de la limite de 50 Mo de l'énoncé
- **Étendue** : 101 pays, 10 cultures, années 1990 à 2013
- **Lignes** : 28 242 brutes, **25 932** après déduplication

> La fusion des températures effectuée en amont par l'auteur a dupliqué **2 310 lignes**. Sans
> `drop_duplicates()`, ces doublons se répartiraient entre entraînement et test : le modèle serait
> évalué sur des lignes qu'il a déjà vues, et les scores seraient surévalués.

**Tâche** — régression : prédire `hg/ha_yield`, le rendement en hectogrammes par hectare
(diviser par 10 pour des kg/ha), à partir du pays, de la culture, de l'année, de la pluviométrie
annuelle, des pesticides utilisés et de la température moyenne.

**Protocole d'évaluation** — découpage **temporel** et non aléatoire : entraînement sur
21 305 lignes de 1990 à 2009, évaluation sur 4 627 lignes de 2010 à 2013, jamais vues.
Un découpage aléatoire mélangerait les années et laisserait le modèle « voir le futur » : les
scores seraient meilleurs, mais mensongers.

Cible entraînée en **logarithme**, les rendements moyens allant de 16 992 hg/ha pour le soja à
198 666 pour la pomme de terre, soit un facteur 12. Sans cette transformation, l'erreur
quadratique se concentrerait sur les cultures à fort rendement et le modèle négligerait les autres.

### Modèle — version 1.0.0

`HistGradientBoostingRegressor` (scikit-learn), graine fixée à 42. Choisi plutôt qu'une forêt
aléatoire, qui dépasserait sur ces données les 100 Mo interdits par l'énoncé.

| | RMSE | MAE | R² |
|---|---|---|---|
| Référence naïve (rendement moyen par culture) | 61 468 | 36 357 | 0.5835 |
| **Modèle 1.0.0** | **23 118** | **12 246** | **0.9411** |
| *Gain* | *−62.4 %* | *−66.3 %* | |

Unités en hg/ha. Le modèle réduit l'erreur absolue moyenne de **66 %** par rapport à la
référence naïve, et explique 94.1 % de la variance contre 58.4 % pour celle-ci.

### Contraintes de l'énoncé

| Contrainte | Seuil | Mesuré | |
|---|---|---|---|
| Taille du modèle | < 100 Mo | **0.531 Mo** | OK |
| Inférence sur CPU | < 1 s | **28.2 ms** à froid, 9.35 ms en médiane | OK |
| Chargement du modèle | — | 11.11 ms | |

Chiffres produits par [`model/train.py`](model/train.py) et enregistrés dans
[`model/metrics.json`](model/metrics.json), avec les versions exactes des bibliothèques utilisées.

**Reproductibilité vérifiée** : deux exécutions successives produisent un `model-1.0.0.joblib` de
même empreinte MD5 et des métriques identiques. Le temps d'inférence, lui, varie avec la charge de
la machine — il reste deux ordres de grandeur sous la limite.

Un cas limite réel à signaler : **le Soudan figure dans le jeu de test sans apparaître dans
l'entraînement**. L'encodeur ordinal le traduit en `NaN`, que HistGradientBoosting traite
nativement comme une valeur manquante, sans lever d'exception.

### Pourquoi la cible en logarithme

Décision arbitrée, pas recopiée : les deux variantes ont été entraînées et comparées
(`model/compare_cible.py`, reproductible).

Le modèle minimise une erreur quadratique exprimée en hg/ha. Or une erreur de 10 % vaut
22 707 hg/ha sur la pomme de terre contre 1 826 sur le soja : au carré, la première coûte
155 fois plus cher. Sans transformation, le modèle a donc intérêt à soigner les cultures à fort
rendement et à négliger les autres. Le logarithme ramène tout à des écarts relatifs, où 10 %
d'erreur pèse pareil quelle que soit la culture.

**Erreur globale — la cible brute est meilleure :**

| | RMSE | MAE |
|---|---|---|
| Sans logarithme | **20 102** | **11 534** |
| Avec logarithme | 23 118 | 12 246 |

**Erreur relative par culture (MAPE) — le logarithme est meilleur sur 8 cultures sur 10 :**

| Culture | Rendement moyen | Sans log | Avec log | Écart |
|---|---|---|---|---|
| Soja | 18 257 | 24,0 % | **16,4 %** | −7,6 |
| Sorgho | 22 424 | 39,3 % | **24,4 %** | **−14,9** |
| Blé | 33 926 | 19,3 % | **14,7 %** | −4,6 |
| Maïs | 46 673 | 28,0 % | **18,4 %** | −9,5 |
| Riz | 47 925 | 19,2 % | **14,3 %** | −4,9 |
| Plantains | 107 470 | 18,2 % | **14,6 %** | −3,5 |
| Ignames | 120 803 | **22,0 %** | 23,3 % | +1,3 |
| Patates douces | 136 090 | 17,6 % | **15,3 %** | −2,4 |
| Manioc | 177 341 | **20,6 %** | 20,2 % | −0,4 |
| Pomme de terre | 227 066 | **12,4 %** | 13,0 % | +0,6 |

**Décision : garder le logarithme.** L'erreur globale en hg/ha est dominée par les cultures à
fort rendement : elle récompense le modèle qui ne s'occupe que d'elles. Le sorgho passe de 39 %
à 24 % d'erreur relative, tandis que les deux cultures qui se dégradent — ignames et pomme de
terre, parmi les trois plus hauts rendements — perdent moins d'un point. Un modèle exploitable
sur les dix cultures vaut mieux qu'un spécialiste de la pomme de terre à la note globale
flatteuse.

À noter : les deux variantes écrasent largement la référence naïve (RMSE 61 468), donc
l'exigence de la section 4.1 est satisfaite dans les deux cas.

### Reproduire l'entraînement

```bash
cd model
python3.12 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python train.py
```

### Fichiers de simulation

[`model/make_samples.py`](model/make_samples.py) produit, depuis le jeu de test, les fichiers à
déposer dans `input/` pour la démonstration :

| Dossier | Contenu | Chemin exercé |
|---|---|---|
| `samples/valid/` | 12 lots de 25 lignes, prélevés à intervalle régulier pour couvrir plusieurs pays et cultures | `output/` + Cosmos DB |
| `samples/invalid/` | colonne manquante, mauvaise extension, fichier vide | `rejected/` |
| `samples/poison/` | pluviométrie à −500 mm | 422 de l'API, 5 tentatives, file `-poison` |

Le rendement réel est conservé dans les lots valides : l'API l'ignore, mais le worker peut le
stocker, ce qui permet au tableau de bord de tracer la courbe « prédit contre réel » de la
section 4.4. `--lots 100` génère de quoi alimenter le test de charge en bonus.

## 4. Déploiement pas à pas

### Reproduire le déploiement depuis zéro

Prérequis : Azure CLI 2.9x connecté sur l'abonnement d'intégration (`az login`), Docker pour une
construction locale facultative, et le rôle Owner sur l'abonnement pour les attributions de rôles.

L'**ordre est contraint**, chaque étape dépendant de la précédente :

```bash
# 1. Socle : groupe, Cosmos DB EN PREMIER, stockage, supervision, Container Apps, identité, budget
bash infra/01-socle.sh

# 2. Application Container Apps servant l'API (le YAML porte les sondes et l'échelle)
bash infra/02-api.sh

# 3. Attributions de rôles — par la propriétaire de l'abonnement, jamais par le pipeline
bash infra/03-roles.sh

# 4. Function App unique et déploiement des trois fonctions
bash infra/04-functions.sh

# 5. Abonnement Event Grid — APRÈS le déploiement du code, sinon la validation du point
#    de terminaison échoue
bash infra/05-eventgrid.sh

# 6. Tableau de bord statique
az storage blob upload --account-name stcropyieldpipe -c '$web' -n index.html \
  -f web/index.html --content-type "text/html; charset=utf-8" --overwrite
```

Ensuite, côté GitHub : dépôt public, environnement `production` avec relecteurs obligatoires, et
les trois secrets non sensibles portés par cet environnement. À partir de là, tout passe par la
CI/CD — `git push` suffit.

Trois contraintes d'ordre qui ne se devinent pas, et qui ont chacune coûté un échec sur ce projet :

| Contrainte | Pourquoi |
|---|---|
| Cosmos DB créé **en premier** | c'est le service le plus souvent refusé faute de capacité ; il valide la région au plus tôt |
| Supervision **avant** Container Apps | sinon la CLI crée son propre espace Log Analytics, sans plafond, hors du groupe |
| Event Grid **après** le code des Functions | Azure valide le point de terminaison à la création de l'abonnement |

### Socle déjà déployé

Script reproductible et commenté : [`infra/01-socle.sh`](infra/01-socle.sh).

| Ressource | Nom | Détail |
|---|---|---|
| Groupe de ressources | `rg-projet-cropyield` | étiquettes `projet=dscc`, `equipe=cropyield` |
| Cosmos DB | `cosmos-cropyield` | Free Tier actif, base `pipeline` à 400 RU/s, conteneur `inferences` clé `/fileName` |
| Stockage | `stcropyieldpipe` | TLS 1.2, accès blob anonyme désactivé, versionnage activé |
| — conteneurs | | `input`, `output`, `rejected`, `models`, `$web` |
| — file d'attente | | `inference-requests` (la file `-poison` est créée par le runtime au 5ᵉ échec) |
| Log Analytics | `log-cropyield` | plafond **0,2 Go/jour**, rétention 30 jours |
| Application Insights | `appi-cropyield` | adossé à `log-cropyield`, dans le groupe du projet |
| Container Apps | `cae-cropyield` | un seul environnement, journaux vers `log-cropyield` |
| Identité managée | `id-github-cropyield` | OIDC, sujet `repo:leticiaBen/pipeline-ml-azure-crop-yield:environment:production` |
| Budget | `budget-projet-cropyield` | 25 $/mois, alertes à 20, 50 et 80 % |
| Attribution de rôle | — | `id-github-cropyield` → **Contributor sur le seul groupe**, aucune attribution au niveau abonnement |

Tableau de bord (encore vide) : `https://stcropyieldpipe.z28.web.core.windows.net/`

### Image de l'API

Construite en local depuis [`api/Dockerfile`](api/Dockerfile), multi-étapes, `python:3.12-slim`,
utilisateur non root `apiuser` (uid 10001), `HEALTHCHECK` sans `curl`.

| Mesure | Local (Mac, arm64) | Runner CI (Ubuntu, amd64) |
|---|---|---|
| Système de fichiers du conteneur | **387 Mo** | **348 Mo** |
| Somme des couches | 411 Mo | — |
| Poussée au registre (compressée) | 112 Mo | 113 Mo |
| Limite de l'énoncé | 500 Mo | 500 Mo |

L'écart entre 387 et 348 Mo vient de l'architecture : les roues scientifiques compilées pour
arm64 sont plus volumineuses que celles pour amd64. Les deux passent largement.

> `docker images` affiche **522 Mo** pour cette image, ce qui semble dépasser la limite. C'est un
> artefact du magasin containerd de Docker Desktop, qui additionne les couches décompressées et
> les blobs compressés : 411 + 112 = 523. La taille réelle, mesurée par `du` à l'intérieur du
> conteneur, est de 387 Mo.

Une première version pesait 816 Mo. Trois réductions, par ordre de rendement :

| Action | Gain |
|---|---|
| Suppression des suites de tests des bibliothèques scientifiques | ~100 Mo |
| `strip --strip-unneeded` sur les bibliothèques natives (205 Mo de `.so`) | ~39 Mo |
| `uvicorn` sans l'extra `[standard]` (uvloop, httptools, watchfiles, websockets…) | ~30 Mo |
| `pip`, `setuptools`, `wheel` retirés de l'image finale | ~13 Mo |
| `pip install --no-compile` et suppression des `__pycache__` | ~5 Mo |

`binutils`, nécessaire à `strip`, reste dans l'étape de construction et ne pèse rien dans l'image
finale : c'est précisément l'intérêt du multi-étapes.

### Secrets GitHub

Trois identifiants, enregistrés **sur l'environnement `production`** et non à l'échelle du dépôt :

| Secret | Contenu |
|---|---|
| `AZURE_CLIENT_ID` | clientId de l'identité managée `id-github-cropyield` |
| `AZURE_TENANT_ID` | tenant de l'abonnement |
| `AZURE_SUBSCRIPTION_ID` | abonnement d'intégration |

Ce sont des identifiants non sensibles, comme l'autorise la section 4.6 : l'authentification se
fait par OIDC, donc aucun mot de passe, aucune clé, aucune chaîne de connexion ne transite ni ne
séjourne dans GitHub. Le dépôt n'a **aucun secret à l'échelle du dépôt** — les portées
d'environnement font que seul un job déclarant `environment: production` peut les lire, ce qui
double la porte d'approbation d'une porte de visibilité. `ci.yml` n'y a pas accès, et n'en a pas
besoin.

### Intégration continue

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) — déclenché sur push vers `main` et sur
pull request. Entièrement sur les runners GitHub : **aucune ressource Azure n'est touchée**, donc
aucun coût et aucun quota en jeu.

| Job | Étapes |
|---|---|
| `qualite` | `ruff check .` sur `api/` et `model/`, puis `pytest` (12 tests) |
| `image` | construction, trois contrôles, puis publication sur GHCR |

L'image est construite avec `load` et non `push` : elle reste locale au runner le temps des
contrôles et **n'est publiée qu'une fois validée**.

**Trois garde-fous automatisés**, pour que les exigences de l'énoncé soient vérifiées par la
machine et non par la mémoire :

| Contrôle | Seuil | Relevé par la CI |
|---|---|---|
| Taille du système de fichiers de l'image | < 500 Mo | 348 Mo |
| Utilisateur du conteneur | non root | `uid=10001` |
| Label `org.opencontainers.image.source` | l'URL du dépôt | conforme |
| Label `org.opencontainers.image.revision` | le SHA du commit | conforme |
| Test de fumée : `/health` | 200 | 200 |
| Test de fumée : `/predict` | 200 | `410147.94` hg/ha en 51,65 ms |
| Test de fumée : pluviométrie négative | 422 | 422 |

L'image porte les **labels OCI standards**. Celui qui compte est
`org.opencontainers.image.source` : c'est lui qui relie le paquet au dépôt sur GHCR, ce qui le
fait apparaître dans l'onglet *Packages* et affiche un lien vers le code sur sa page.
`org.opencontainers.image.revision` est renseigné depuis `github.sha`, de sorte qu'une image
récupérée du registre dit de quel commit elle vient — en plus de son étiquette. Les deux sont
vérifiés par la CI : si le label `source` disparaissait, le paquet redeviendrait orphelin sans
que personne ne s'en aperçoive.

Les étiquettes suivent l'énoncé — version **et** SHA du commit :

```
ghcr.io/leticiaben/pipeline-ml-azure-crop-yield/api:1.0.0
ghcr.io/leticiaben/pipeline-ml-azure-crop-yield/api:<sha>
```

Le nom est forcé en minuscules, GHCR refusant `leticiaBen` tel quel. Aucun secret n'est
nécessaire : le `GITHUB_TOKEN` fourni par la plateforme suffit, et la publication est
conditionnée à un push sur `main` — une pull request venant d'un fork n'a pas le droit d'écrire
dans le registre, et n'en a pas besoin.

### Le paquet GHCR est public, et vérifié

Container Apps pourra donc le tirer **sans aucun identifiant**, ce qui évite le secret de
registre qu'aurait imposé un paquet privé (section 6 de l'énoncé).

Vérifié non pas dans l'interface, mais par une requête **anonyme** au registre — exactement ce
que fera Container Apps :

| Vérification | Résultat |
|---|---|
| Manifeste de `:1.0.0` sans identifiants | HTTP 200 |
| Manifeste par SHA de commit | HTTP 200 |
| Étiquettes listables en anonyme | 6 |
| Taille distribuée | 114 Mo, 10 couches |
| Utilisateur déclaré dans l'image | `apiuser` |
| Plateforme | `linux/amd64` |

Les cinq labels OCI sont bien présents sur l'image publiée :

```
org.opencontainers.image.title       API de prediction du rendement agricole
org.opencontainers.image.description Inference du rendement agricole en hg/ha ...
org.opencontainers.image.source      https://github.com/leticiaBen/pipeline-ml-azure-crop-yield
org.opencontainers.image.version     1.0.0
org.opencontainers.image.revision    822dac531f81f845e97b86e043fac37a7fb70a09
```

> Note pratique : la visibilité d'un paquet GHCR **ne peut pas** être changée par l'API REST ni
> par `gh` — aucun endpoint ne l'expose. C'est une opération d'interface web uniquement, à faire
> depuis *Package settings* → *Danger Zone* → *Change visibility*.

**Reste à faire, et dans cet ordre imposé :** l'abonnement Event Grid ne peut être créé qu'après
le premier déploiement du code Functions. Les attributions de rôles de la Function App
(Storage Blob Data Owner, Storage Queue Data Contributor, Cosmos DB Built-in Data Contributor)
attendent que celle-ci existe et devront être appliquées par la propriétaire de l'abonnement :
l'identité GitHub, simple Contributor, ne peut pas créer d'attributions de rôles. Commandes
préparées dans [`infra/03-roles.sh`](infra/03-roles.sh).

### Déploiement en production

[`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) — déclenché **après** la CI
(`workflow_run`) et non sur le push : l'image étiquetée avec le SHA doit exister sur GHCR avant
que Container Apps ne la tire. Deux workflows sur le même push s'exécuteraient en parallèle et le
déploiement perdrait la course.

**Deux jobs.** `decider` détermine si quelque chose de déployable a changé ; `deploy`, qui porte
l'environnement `production`, n'est **même pas créé** pour un commit de documentation. Aucune
demande d'approbation ne part alors, et l'équipe n'est pas sollicitée pour une correction de
faute dans un README.

Le filtre retient `api/`, `model/`, `functions/` et `deploy.yml` lui-même, en excluant les `*.md`
— le `.dockerignore` exclut déjà le Markdown du contexte de construction, donc un README ne
change pas l'image. Un déclenchement manuel (`workflow_dispatch`) passe outre le filtre.

Conséquence assumée : après un commit de documentation, `GET /version` renvoie un commit
antérieur à `HEAD`. Le critère de la section 4.6 reste satisfait — un commit **de code** sur
`main` met bien à jour la production — et le résumé d'exécution l'explique explicitement.

| Étape | Rôle |
|---|---|
| Commit à déployer | lit `workflow_run.head_sha`, **pas** `github.sha` |
| Récupération du code | `checkout` avec `ref:` explicite sur ce SHA, puis garde-fou qui compare `git rev-parse HEAD` au SHA attendu |
| Faut-il déployer ? | diff entre le commit et son parent, filtré sur les chemins déployables |
| L'image existe-t-elle sur GHCR ? | `docker manifest inspect`, échec clair avant d'appeler Azure |
| Connexion à Azure | OIDC, identité managée, **aucun secret Azure** |
| Mise à jour de Container Apps | `--image ...:<sha>` et `--set-env-vars GIT_SHA=<sha>` |
| Vérification | `GET /version` doit renvoyer le SHA déployé |
| Construction du paquet des Functions | zip des 3 fichiers, ni tests ni `.venv` |
| Déploiement de la Function App | `config-zip --build-remote`, dépendances installées côté Azure |
| Vérification de l'indexation | les **trois** fonctions doivent apparaître, sinon échec |
| Fumée des Functions | `/api/recent` doit répondre 200 |
| Fumée finale | `/predict` à 200, pluviométrie négative à 422 |

L'ordre suit l'énoncé : Container Apps d'abord, Function App ensuite.

> **Pourquoi vérifier l'indexation.** Un déploiement de Function App peut réussir tout en laissant
> `0 functions loaded`, et rien dans les logs de déploiement ne le signale — seul Application
> Insights porte la cause (`FunctionLoadError`). C'est arrivé sur ce projet avec un paramètre mal
> nommé. Sans ce contrôle, une modification de `function_app.py` pourrait passer la CI au vert et
> le déploiement se dire réussi, sans que l'application serve quoi que ce soit.

**Le job déclare `environment: production`**, ce qui remplit deux rôles d'un coup : la porte
d'approbation à 5 relecteurs, et le contexte du sujet fédéré OIDC. Sans cette ligne,
`azure/login` échoue.

#### Trace du déploiement réussi

| | |
|---|---|
| Commit | `4bfdebb0e288b5ac17070ecc6c8e3de5e8c1acdc` |
| Approuvé par | @NourMontacer01 — **pas** l'autrice du commit |
| Image déployée | `ghcr.io/leticiaben/pipeline-ml-azure-crop-yield/api:4bfdebb…` |
| `GET /version` | `{"api_version":"1.0.0","model_version":"1.0.0","commit":"4bfdebb…"}` |
| `POST /predict` | `410147.94` hg/ha en 9,32 ms |
| Pluviométrie négative | 422 |

Le champ `commit` de `/version` correspond exactement au SHA déployé : c'est le « Terminé quand »
de la section 4.6, **vérifié automatiquement par le workflow lui-même**, qui échoue si l'API sert
encore une version antérieure.

#### Pourquoi déployer par SHA et non par étiquette

Container Apps **ne retire pas** une image dont l'étiquette n'a pas changé. Un déploiement sur
`:1.0.0` donnerait l'illusion d'avoir fonctionné sans rien changer — c'est ce qui s'est produit
avant ce correctif : la révision active servait encore l'image figée à la création de
l'application, sans le champ `commit` ajouté depuis. Chaque commit produit une étiquette neuve,
donc une révision neuve et un vrai `pull`.

## 5. Exemple d'appel

L'API n'est pas encore déployée ; les exemples ci-dessous viennent de l'image Docker exécutée en
local, et seront repris tels quels avec l'URL publique une fois Container Apps en place.

```bash
curl -X POST http://localhost:8000/predict -H "Content-Type: application/json" \
  -d '{"Area":"France","Item":"Potatoes","Year":2012,
       "average_rain_fall_mm_per_year":867,"pesticides_tonnes":72000,"avg_temp":11.2}'
```

```json
{"predicted_yield_hg_ha": 410147.94, "model_version": "1.0.0", "inference_ms": 3.77}
```

Les quatre points de terminaison, relevés sur le conteneur :

| Appel | Réponse |
|---|---|
| `GET /health` | `{"status":"ok","model_loaded":true,"model_load_ms":1511.79,"model_version":"1.0.0","error":null}` |
| `GET /version` | `{"api_version":"1.0.0","model_version":"1.0.0"}` |
| `GET /metrics` | `{"total_calls":9,"predictions":6,"errors":3,"avg_latency_ms":20.78,...}` |

### Le rejet qui alimente la file poison

```bash
curl -X POST http://localhost:8000/predict -H "Content-Type: application/json" \
  -d '{"Area":"France","Item":"Potatoes","Year":2012,
       "average_rain_fall_mm_per_year":-500,"pesticides_tonnes":72000,"avg_temp":11.2}'
```

```json
{"detail":[{"type":"greater_than_equal",
            "loc":["body","average_rain_fall_mm_per_year"],
            "msg":"Input should be greater than or equal to 0",
            "input":-500,"ctx":{"ge":0.0}}]}
```

**HTTP 422.** C'est ce code qui déclenchera les 5 tentatives du worker puis l'envoi dans
`inference-requests-poison`. Les trois lignes de `samples/poison/pluie_negative.csv` ont été
passées à l'API conteneurisée : les trois renvoient 422.

### Prédit contre réel sur un vrai lot

Six premières lignes de `samples/valid/batch_001.csv`, envoyées au conteneur :

| Pays | Culture | Année | Réel | Prédit | Écart |
|---|---|---|---|---|---|
| Albania | Maize | 2010 | 66 790 | 58 645 | −12 % |
| Albania | Potatoes | 2010 | 231 111 | 160 434 | −31 % |
| Albania | Soybeans | 2010 | 16 667 | 19 003 | +14 % |
| Albania | Wheat | 2010 | 39 905 | 34 653 | −13 % |
| Albania | Maize | 2011 | 59 869 | 58 645 | −2 % |
| Albania | Potatoes | 2011 | 242 211 | 160 434 | −34 % |

La pomme de terre albanaise est nettement sous-estimée, et c'est instructif : son rendement a
fortement progressé après 2009, or le modèle n'a appris que sur 1990-2009. C'est la limite
assumée du découpage temporel — le modèle ne peut pas extrapoler une tendance qu'il n'a pas vue.
Un découpage aléatoire masquerait ce défaut en lui donnant des années postérieures à apprendre.


## 6. Le pipeline événementiel en fonctionnement

Une **seule** Function App, `func-cropyield` (Flex Consumption FC1, Python 3.12, 512 Mo), contient
les trois fonctions — contrainte du plan, qui n'héberge qu'une application :

```
func-cropyield/dispatcher   eventGridTrigger
func-cropyield/worker       queueTrigger
func-cropyield/recent       httpTrigger
```

Abonnement Event Grid `blob-to-dispatcher`, filtré sur `Microsoft.Storage.BlobCreated` et le
préfixe `/blobServices/default/containers/input/`.

### L'événement reçu par le dispatcher

Champs effectivement exploités, relevés dans les traces :

```json
{
  "url": "https://stcropyieldpipe.blob.core.windows.net/input/pluie_negative.csv",
  "eTag": "0x8DF4AF5A5AAF0E2",
  "contentLength": 311,
  "api": "PutBlob"
}
```

### Le message publié dans la file

```json
{
  "blobName": "pluie_negative.csv",
  "eTag": "0x8DF4AF5A5AAF0E2",
  "size": 311,
  "enqueuedAt": "2026-11-25T13:11:45.123456+00:00"
}
```

Encodé en **Base64** dans la file — voir le piège plus bas, c'est loin d'être un détail.

### Les trois chemins, éprouvés

| Chemin | Fichier déposé | Résultat observé |
|---|---|---|
| **Valide** | `batch_002.csv` | `output/batch_002.csv.json`, 25 lignes en **509 ms**, document Cosmos, visible dans `/api/recent` |
| **Invalide** | `colonne_manquante.csv` | `rejected/colonne_manquante.csv` + `.motif.json`, motif `colonnes manquantes: avg_temp`, posé aussi en métadonnée du blob |
| **Empoisonné** | `pluie_negative.csv` | 422 de l'API, **5 tentatives**, puis `inference-requests-poison` |

Extrait du résultat valide, prédit contre réel :

| Pays | Culture | Année | Réel | Prédit | Inférence |
|---|---|---|---|---|---|
| Bangladesh | Soybeans | 2011 | 15 898 | 15 410 | 65,2 ms |
| Bangladesh | Sweet potatoes | 2011 | 97 962 | 104 644 | 4,5 ms |
| Bangladesh | Wheat | 2011 | 26 012 | 25 790 | 4,7 ms |

### Le scénario d'échec, tel qu'enregistré

```
13:11:45  dispatcher : pluie_negative.csv mis en file
13:11:50  worker : pluie_negative.csv (essai 1, id ffcf9ebe79e088f8c5914fed0ed9b278)
13:12:42  worker : pluie_negative.csv (essai 2, id ffcf9ebe79e088f8c5914fed0ed9b278)
13:13:19  worker : pluie_negative.csv (essai 3, id ffcf9ebe79e088f8c5914fed0ed9b278)
13:13:51  worker : pluie_negative.csv (essai 4, id ffcf9ebe79e088f8c5914fed0ed9b278)
13:14:23  worker : pluie_negative.csv (essai 5, id ffcf9ebe79e088f8c5914fed0ed9b278)
          -> Message has reached MaxDequeueCount of 5.
             Moving message to queue 'inference-requests-poison'.
```

Deux choses à y lire. Les tentatives sont espacées d'environ 30 secondes, ce qui correspond au
`visibilityTimeout` du `host.json`. Et **l'identifiant d'idempotence est identique sur les cinq** :
`sha256(nom du blob + ETag)` ne dépend pas du nombre de tentatives, donc rejouer un message ne
crée jamais de doublon — ni dans `output/` grâce à l'`overwrite`, ni dans Cosmos grâce à l'upsert.

Les exceptions du worker ne sont **pas rattrapées**, volontairement : c'est le runtime qui compte
les échecs. Un `try/except` bien intentionné désactiverait tout le mécanisme de reprise.


## 6bis. Tableau de bord

![Tableau de bord](docs/captures/tableau-de-bord.jpg)

**https://stcropyieldpipe.z28.web.core.windows.net/**

Page statique unique dans le conteneur `$web` — Static Web Apps est souvent hors des régions
autorisées pour un compte Azure for Students. Source de données unique : `GET /api/recent`, avec
un CORS limité à l'origine de ce site. Actualisation toutes les 30 s, et au retour sur l'onglet.

| | |
|---|---|
| 4 tuiles | lots traités, lignes prédites, écart moyen, version du modèle |
| Graphique 1 | prédit contre réel, par lot |
| Graphique 2 | rendement moyen par culture, 9 cultures sur la capture |
| Tableau | 20 dernières inférences, écart en rouge au-delà de 10 % |

Le « Terminé quand » de la section 4.4 est atteint : `batch_004.csv` déposé dans `input/` est
apparu dans le tableau de bord **sans aucune action manuelle**.

Détail du [`web/README.md`](web/README.md) : deux bugs n'ont été trouvés qu'en ouvrant la page
dans un navigateur — une empreinte SRI fausse qui supprimait tous les graphiques, et un attribut
`hidden` neutralisé par une règle `display: flex`.

## 7. Observabilité

Un espace **Log Analytics** `log-cropyield`, plafonné à **0,2 Go/jour**, et une ressource
**Application Insights** `appi-cropyield` adossée à cet espace — tous deux créés explicitement
dans le groupe du projet. Sans cela, la CLI crée son propre espace, sans plafond, éventuellement
hors du groupe, qui survivrait à sa suppression.

Consommation réelle : 8,6 Mo le jour de la mise au point, 0,1 Mo les jours suivants. Le plafond
n'a jamais été approché.

### Les deux métriques personnalisées

Émises par l'API via la distribution Azure Monitor OpenTelemetry :

| Métrique | Relevé |
|---|---|
| `inferences_total` | compteur, **80 inférences** servies |
| `model_latency_ms` | histogramme de la latence du modèle |

### Les trois requêtes KQL

Détail et variantes dans [`docs/kql.md`](docs/kql.md).

**1. Inférences par heure**

```kusto
customMetrics
| where name == "inferences_total"
| summarize inferences = sum(valueSum) by heure = bin(timestamp, 1h)
| order by heure asc
```

```
2026-11-24 22:00        1
2026-11-25 12:00        2
2026-11-25 13:00       26
2026-11-25 14:00       51
```

![Inférences par heure](docs/captures/kql-1-inferences-par-heure.jpg)

**2. Les 5 fichiers les plus lents**

```kusto
traces
| where cloud_RoleName == "func-cropyield"
| where message startswith "worker: " and message has "traite"
| parse message with "worker: " fichier:string " traite, " lignes:int " lignes en " duree:real " ms"
| summarize duree_ms = max(duree), lignes = max(lignes) by fichier
| top 5 by duree_ms desc
```

```
batch_002.csv      509 ms   25 lignes
batch_003.csv      434 ms   25 lignes
batch_004.csv      391 ms   25 lignes
```

![Les 5 fichiers les plus lents](docs/captures/kql-2-fichiers-les-plus-lents.jpg)

**3. Répartition des codes HTTP**

```kusto
requests
| summarize appels = count() by code = tostring(resultCode), operation = name
| order by appels desc
```

```
200  GET /health       970
200  POST /predict      27
200  recent             20
  0  worker             14
422  POST /predict      13     <- les fichiers empoisonnés
200  GET /version       10
  0  dispatcher          7
404  GET /favicon.ico    1
```

![Répartition des codes HTTP](docs/captures/kql-3-codes-http.jpg)

Les **422** sont le chemin empoisonné rendu visible : la validation Pydantic refuse
la pluviométrie négative, le worker réessaie, puis le message part en file `-poison`.

### L'alerte

| | |
|---|---|
| Nom | `alerte-erreurs-pipeline` |
| Type | alerte de journal, évaluée toutes les **15 min** |
| Condition | `Count > 3` sur la table `exceptions`, fenêtre de 15 min |
| Sévérité | 2 |
| Action | groupe `ag-cropyield`, notification par e-mail |

Le seuil de 3 n'est pas arbitraire : **un fichier empoisonné produit 5 exceptions**, le worker
réessayant 5 fois avant la file `-poison`. L'alerte a donc été déclenchée volontairement en
déposant `poison_alerte.csv` dans `input/` — par le chemin d'échec prévu du projet, sans artifice.
Relevé au moment du déclenchement : **7 exceptions** sur la fenêtre de 15 minutes, et la cause
exacte dans les détails :

```
ValueError: poison_alerte.csv ligne 1 refusee par l'API (422)
```

![Alerte déclenchée](docs/captures/alerte-declenchee.jpg)

Relevé dans le portail : `alerte-erreurs-pipeline`, gravité **2 - Avertissement**, ressource
`appi-cropyield`, déclenchée le **28/11/2026 à 21:32**, puis repassée à *Résolu* lorsque les
exceptions sont sorties de la fenêtre de 15 minutes.

> Pour la retrouver dans le portail, il faut **retirer le filtre « Condition d'alerte :
> Déclenché »**, actif par défaut : une alerte résolue n'y apparaît pas, et la liste affiche
> « Aucune alerte trouvée » alors que la règle s'est bien déclenchée.

> **Piège de la CLI, à connaître** : `az monitor app-insights query` applique un `--offset` de
> **1 heure par défaut**, qui s'intersecte avec le filtre temporel de la requête. Un `ago(5d)`
> dans le KQL ne sert à rien sans `--offset 5d` : la commande renvoie zéro ligne et laisse croire
> qu'aucune télémétrie n'est collectée. Cela m'a fait conclure à tort, pendant un moment, que les
> métriques personnalisées n'arrivaient pas.


## 8. Restrictions Azure for Students rencontrées

| Restriction | Ce que nous avons vu | Solution appliquée |
|---|---|---|
| Dépôt GitHub privé : relecteurs obligatoires indisponibles | Règle absente des offres Free, Pro et Team ; le sujet OIDC `environment:production` devenait inutilisable | Dépôt passé en **public**, environnement `production` avec 5 relecteurs, auto-approbation interdite, contournement administrateur désactivé |
| Régions imposées (5 pour cet abonnement) | `Allowed resource deployment regions` : francecentral, denmarkeast, norwayeast, polandcentral, austriaeast | Croisement avec `az functionapp list-flexconsumption-locations` : `denmarkeast` éliminée, `francecentral` retenue (section 2) |
| Un seul Cosmos DB Free Tier par abonnement | Vérifié avant création : aucun compte Cosmos existant, le Free Tier était disponible | Compte créé avec `--enable-free-tier true` dès la première commande, l'option ne pouvant pas être ajoutée après coup |
| Un seul environnement Container Apps | Quota vérifié avant création : aucun environnement existant | Un unique environnement `cae-cropyield` ; staging et production seront deux applications ou deux révisions dedans |
| Aucun droit d'administration Entra ID | — | Déploiement par identité managée attribuée par l'utilisateur et informations d'identification fédérées : aucune app registration, aucun service principal, aucun secret Azure dans GitHub |
| `DefaultResourceGroup-*` préexistant | Un `DefaultResourceGroup-PAR` subsiste d'un TP antérieur | Espace Log Analytics créé explicitement dans le groupe du projet pour ne pas en générer un nouveau ; celui qui existe sera traité avant la preuve de suppression finale |
| **OIDC : sujet immuable non documenté** | `AADSTS700213: No matching federated identity record found for presented assertion subject 'repo:leticiaBen@93777455/pipeline-ml-azure-crop-yield@1469854412:environment:production'` | GitHub présente désormais un sujet contenant les **identifiants numériques** du compte et du dépôt, et non les seuls noms. L'énoncé donne la forme `repo:<compte>/<depot>:environment:production`, qui ne correspond plus. Une seconde identification fédérée a été créée avec le sujet exact lu dans le message d'erreur ; les deux coexistent. |
| GHCR répond 404 au lieu de 406 | Vérification d'existence d'image en échec alors que l'image était publiée | L'en-tête `Accept` ne couvrait pas `application/vnd.oci.image.manifest.v1+json`, le type réel du manifeste. GHCR répond alors 404, ce qui fait croire à une image absente. Remplacé par `docker manifest inspect`, qui négocie lui-même les types. |
| **Encodage des messages de file** | Le message atteint `maxDequeueCount` en 6 secondes et part en file poison **sans aucune trace du worker** | Le déclencheur Functions attend du **Base64** (`QueuesOptions.MessageEncoding`, visible dans les traces de démarrage), alors que le SDK `azure-storage-queue` n'encode rien par défaut. La liaison échoue avant le code utilisateur, d'où l'absence de trace. Corrigé par `TextBase64EncodePolicy` côté dispatcher. |
| **Nom du paramètre d'une fonction HTTP** | `0 functions loaded`, et un déploiement annoncé comme réussi | `@app.route` n'accepte pas d'`arg_name`, contrairement à `event_grid_trigger` et `queue_trigger` : le paramètre **doit** s'appeler `req`. Et cette seule erreur fait échouer l'indexation des **trois** fonctions. Cause visible uniquement dans Application Insights : `FunctionLoadError`. |
| **`workflow_run` et le code récupéré** | `cp: cannot stat 'functions/function_app.py': No such file or directory` | Le job n'avait aucun `checkout` : ses premières étapes n'appelaient que `az` et `curl`. Ajouté — avec `ref:` **explicite** sur `workflow_run.head_sha`, car sur cet événement `actions/checkout` récupère par défaut la pointe de la branche et non le commit déclencheur. Un garde-fou compare désormais `git rev-parse HEAD` au SHA attendu. |
| *à compléter au fil du projet* | | |

## 9. Structure du dépôt

| Dossier | Contenu |
|---|---|
| `model/` | Script d'entraînement, `requirements.txt` figé, modèle versionné |
| `api/` | API FastAPI d'inférence, Dockerfile multi-étapes, tests pytest |
| `functions/` | `function_app.py` (dispatcher, worker, recent), `host.json`, `requirements.txt` |
| `web/` | Tableau de bord statique (HTML/JS + Chart.js) |
| `infra/` | Script `az` commenté de création du socle |
| `docs/` | Schéma d'architecture, captures, rapport de coûts, journal de temps |
| `.github/workflows/` | `ci.yml` (lint, tests, image GHCR), `deploy.yml` (OIDC → Azure) |

## 10. Équipe

Cinq membres. L'énoncé prévoit des équipes de 3 (recommandé) ou 4 : effectif à confirmer
auprès de l'enseignante.

| Membre | Partie présentée en soutenance |
|---|---|
| [@leticiaBen](https://github.com/leticiaBen) | *à répartir* |
| [@NourMontacer01](https://github.com/NourMontacer01) | *à répartir* |
| [@Essid01](https://github.com/Essid01) | *à répartir* |
| [@Yacine-BJ](https://github.com/Yacine-BJ) | *à répartir* |
| [@hibabouchaala](https://github.com/hibabouchaala) | *à répartir* |

Les cinq sont relecteurs de l'environnement `production` : un déploiement vers Azure doit être
approuvé par un membre **autre** que l'auteur du commit (`prevent_self_review`), et les
administrateurs ne peuvent pas contourner la porte (`can_admins_bypass: false`).

Un membre détient l'**abonnement d'intégration** (celui qui porte l'enveloppe de 25 $) ; les
autres travaillent en local avec Docker, Azure Functions Core Tools et Azurite, et déploient
par la CI/CD sans accès Azure personnel.

## 11. Coûts

Rapport complet : [`docs/rapport-couts.md`](docs/rapport-couts.md).

**Coût réel : 0,0374 €** pour une enveloppe de 25 $, soit **0,13 %** du budget.

![Analyse du coût](docs/captures/couts.jpg)

| Service | Coût |
|---|---|
| Azure Container Apps | 0,0197 € |
| Storage | 0,0127 € |
| Azure Monitor | 0,0050 € |
| Cosmos DB, Functions, Event Grid, Log Analytics, Bandwidth | 0,0000 € |

Groupe de ressources étiqueté `projet=dscc` et `equipe=cropyield`, budget de 25 $ avec alertes à
20, 50 et 80 %, toutes actives et jamais déclenchées.

La décision la plus structurante pour la facture a été de publier l'image sur **GitHub Container
Registry** plutôt que sur un ACR Basic à ≈0,17 $/jour : sur 15 jours, cela aurait représenté
**≈2,50 $**, soit plus de soixante fois le coût total réel du projet.
