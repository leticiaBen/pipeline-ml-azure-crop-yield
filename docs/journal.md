# Journal de temps — livrable L4

Une ligne par séance de travail. Les durées sont à ajuster par chaque membre.

| Date | Membre | Tâche | Durée | Blocage |
|---|---|---|---|---|
| 24/11/2026 | leticiaBen | Création du dépôt GitHub et de l'arborescence (`model/`, `api/`, `functions/`, `web/`, `infra/`, `docs/`, workflows) | 1h00 | — |
| 24/11/2026 | leticiaBen | Choix de la région Azure : relevé des régions autorisées, croisement avec Flex Consumption, Container Apps et Cosmos DB, comparaison des tarifs sur l'API publique des prix | 0h30 | `denmarkeast` autorisée mais sans Flex Consumption : 1 région sur 5 éliminée d'office |
| 24/11/2026 | leticiaBen | Déploiement du socle Azure : groupe étiqueté, Cosmos DB Free Tier, stockage et conteneurs, Log Analytics plafonné, Application Insights, environnement Container Apps, identité managée OIDC, budget 25 $ | 0h45 | Environnement Container Apps : 8 min de provisionnement. Sujet fédéré corrompu par zsh (voir décisions) |
| 24/11/2026 | leticiaBen | Attribution du rôle Contributor à l'identité GitHub, limité au groupe de ressources ; vérification du moindre privilège | 0h10 | — |
| 24/11/2026 | leticiaBen | Enregistrement des 3 identifiants Azure comme secrets d'environnement `production` ; scan de sécurité de l'arbre de travail | 0h10 | — |
| 24/11/2026 | leticiaBen | Section 4.1 : environnement Python 3.12, `train.py`, entraînement, évaluation contre la référence naïve, export du modèle 1.0.0, `requirements.txt` figé, lots de simulation | 1h15 | `metrics.json` annonçait Python 3.13.7 au lieu de 3.12.7 : `os.popen("python3 --version")` interrogeait le Python du système et non celui de l'environnement virtuel |
| 24/11/2026 | leticiaBen | Comparaison chiffrée cible brute contre cible en logarithme, par culture ; décision et documentation | 0h20 | — |
| 24/11/2026 | leticiaBen | Section 4.2 : API FastAPI (4 endpoints, validation Pydantic), 12 tests pytest, configuration ruff | 1h30 | — |
| 24/11/2026 | leticiaBen | Dockerfile multi-étapes, construction et réduction de l'image, tests du conteneur de bout en bout | 1h20 | Image initiale à 816 Mo contre une limite de 500 Mo ; `docker images` annonce une taille trompeuse |
| 24/11/2026 | leticiaBen | Section 4.6 : `ci.yml` (lint, tests, image GHCR), trois garde-fous automatisés, config ruff centralisée | 0h50 | Mesure de taille initialement fondée sur le mauvais chiffre ; versions d'actions obsolètes |
| 24/11/2026 | leticiaBen | Réattribution des 4 commits au compte GitHub | 0h15 | Aucune identité Git sur la machine : les 3 premiers commits n'étaient rattachés à aucun compte |
| 24/11/2026 | leticiaBen | Labels OCI sur l'image et contrôle en CI | 0h20 | Le Dockerfile n'avait aucun LABEL : le paquet GHCR n'était relié à aucun dépôt |
| 24/11/2026 | leticiaBen | Passage du paquet GHCR en public et vérification de l'accès anonyme au registre | 0h10 | La visibilité d'un paquet GHCR n'est modifiable que dans l'interface web |
| 24/11/2026 | leticiaBen | Section 4.6 : `deploy.yml`, création de l'application Container Apps, `/version` expose le commit, plan de tournage | 1h40 | Deux échecs de déploiement : vérification d'image bricolée, puis sujet OIDC immuable |
| 25/11/2026 | leticiaBen | Correction du sujet OIDC, déploiement réussi et vérifié de bout en bout | 0h30 | — |
| 25/11/2026 | leticiaBen | Section 4.3 : rôles de l'identité, abonnement Event Grid, épreuve des trois chemins | 1h00 | Encodage Base64 des messages de file : échec sans aucune trace |
| 25/11/2026 | leticiaBen | `deploy.yml` : déploiement de la Function App et vérification de l'indexation | 0h20 | — |
| 25/11/2026 | leticiaBen | Correction : `deploy.yml` n'avait pas de `checkout` | 0h10 | — |
| 25/11/2026 | leticiaBen | Section 4.4 : agrégat par culture dans Cosmos, page du tableau de bord, dépôt dans `$web`, vérification dans un navigateur | 1h10 | Empreinte SRI fausse, et `hidden` neutralisé par `display: flex` |
| 25/11/2026 | leticiaBen | `deploy.yml` : job de décision, les commits de documentation ne déclenchent plus d'approbation | 0h20 | — |
| 28/11/2026 | leticiaBen | Section 4.5 : groupe d'actions, alerte sur les exceptions, déclenchement volontaire, 3 requêtes KQL éprouvées | 1h00 | `--offset` par défaut d'une heure sur `az monitor app-insights query` |
| 29/11/2026 | leticiaBen | Captures des 3 requêtes KQL et de l'alerte déclenchée dans le portail | 0h40 | Filtre « Condition d'alerte : Déclenché » actif par défaut, qui masque les alertes résolues |
| 29/11/2026 | leticiaBen | Section 4.7 : rapport de coûts, relevé Cost Management, capture | 0h30 | Les étiquettes d'un groupe ne sont pas propagées aux enregistrements de coût |
| 30/11/2026 | leticiaBen | Schéma d'architecture en SVG, script de narration et fichier de commandes pour la vidéo | 0h50 | — |
| 24/11/2026 | leticiaBen | Changement de sujet : passage de la classification de commentaires YouTube à la prédiction du rendement agricole. Lecture de l'énoncé, recadrage du dépôt, passage en public, renommage, environnement `production`, correction du `.gitignore`, réécriture des README | 0h45 | `.gitignore` ignorait `*.joblib`, ce qui empêchait de commiter le modèle versionné attendu par le livrable L1 |

## Total par membre

| Membre | Total |
|---|---|
| leticiaBen | 17h30 |
| NourMontacer01 | — |
| Essid01 | — |
| Yacine-BJ | — |
| hibabouchaala | — |

## Décisions

**24/11/2026 — Jeu de données.** Abandon de la classification de commentaires YouTube au profit
du *Crop Yield Prediction Dataset* (Kaggle, `patelris`, données FAO et Banque mondiale). Tâche de
régression : prédire le rendement en hg/ha. Jeu de données ouvert, ≈ 2 Mo, bien sous la limite de
50 Mo de l'énoncé.

**24/11/2026 — Découpage temporel plutôt qu'aléatoire.** Entraînement sur 1990–2009, test sur
2010–2013. Un découpage aléatoire mélangerait les années et laisserait le modèle « voir le
futur » : les scores seraient flatteurs mais malhonnêtes. Argument à défendre en soutenance.

**24/11/2026 — Modèle.** `HistGradientBoostingRegressor` plutôt qu'une Random Forest : une forêt
sur ce jeu de données dépasse facilement 100 Mo, ce que l'énoncé interdit. Cible entraînée en
logarithme, les rendements variant d'un facteur 10 selon la culture.

**24/11/2026 — Dépôt public.** Le dépôt était privé. Les relecteurs obligatoires d'un
environnement GitHub ne sont pas disponibles sur les offres Free, Pro et Team pour un dépôt privé,
ce qui rendait impossible le sujet fédéré OIDC `environment:production` de la section 6. Dépôt
passé en public et renommé `pipeline-ml-azure-crop-yield`. Historique vérifié : aucun secret.

**24/11/2026 — Environnement `production` protégé.** Les cinq membres sont relecteurs
obligatoires, l'auto-approbation est interdite et le contournement administrateur est désactivé.
Un déploiement vers Azure exige donc l'approbation d'un membre autre que l'auteur du commit.
Première tentative échouée et instructive : GitHub avait renvoyé un `200 OK` avec une liste de
relecteurs **vide**, parce que les invitations n'étaient pas encore acceptées (permission `read`
au lieu de `write`). Une porte d'approbation sans relecteur aurait bloqué tout déploiement.

**24/11/2026 — À vérifier auprès de l'enseignante.** L'énoncé prévoit des équipes de 3
(recommandé) ou 4 étudiants ; nous sommes 5. Confirmer que c'est accepté et noter la réponse ici.

**24/11/2026 — Région retenue : `francecentral`.** Sur les 5 régions autorisées par la politique
de l'abonnement, `denmarkeast` ne propose pas Flex Consumption et a été éliminée. Les 4 autres
passaient les trois tests. `francecentral` a été retenue parce qu'elle est la moins chère sur les
deux seuls postes facturables du projet (stockage 0,0172 €/Go/mois, ingestion de logs
0,5611 €/Go), la plus mature donc la moins susceptible de refuser pour capacité, et surtout parce
que l'abonnement y héberge déjà trois groupes de ressources fonctionnels — une preuve concrète
plutôt qu'un pari. Justification détaillée dans la section 2 du README.

**24/11/2026 — Piège zsh sur le sujet fédéré OIDC, à retenir.** La commande
`--subject "repo:$REPO:environment:production"` a produit `repo:nvironment:production`. Sous zsh,
`$REPO:e` est interprété comme le modificateur d'historique « extension du nom de fichier », qui
est vide ici, et le `e` de `environment` est consommé au passage. Les accolades `${REPO}` sont
obligatoires. Détecté en relisant la sortie de la commande ; non détecté, il aurait produit un
`AADSTS700213` au premier déploiement, erreur que l'énoncé signale sans en donner cette cause.

**24/11/2026 — Ordre de création respecté.** Cosmos DB avant tout le reste (service le plus
souvent refusé pour capacité : il valide la région au plus tôt — abouti en 1 min 37), puis la
supervision avant Container Apps, pour éviter que la CLI ne crée son propre espace Log Analytics
sans plafond et hors du groupe de ressources.

**24/11/2026 — Moindre privilège de l'identité GitHub.** L'identité `id-github-cropyield` a
reçu le rôle **Contributor sur le seul groupe de ressources**, et rien d'autre : zéro attribution
au niveau de l'abonnement, et aucun rôle lui permettant d'attribuer des rôles (ni Owner, ni User
Access Administrator, ni RBAC Administrator). Vérifié par `az role assignment list --all`, qui
renvoie exactement une ligne. Conséquence assumée : les attributions de rôles de la Function App
devront être appliquées à la main par la propriétaire de l'abonnement, hors du pipeline CI/CD —
commandes préparées dans `infra/03-roles.sh`. `--assignee-object-id` est utilisé partout pour
éviter toute lecture de l'annuaire Entra ID, interdite aux comptes étudiants.

**24/11/2026 — Secrets portés par l'environnement, pas par le dépôt.** `AZURE_CLIENT_ID`,
`AZURE_TENANT_ID` et `AZURE_SUBSCRIPTION_ID` sont enregistrés comme secrets de l'environnement
`production` plutôt qu'à l'échelle du dépôt. Seul un job déclarant `environment: production` peut
donc les lire — ce qui est de toute façon obligatoire, le sujet fédéré OIDC l'exigeant. `ci.yml`
n'y a aucun accès. Le dépôt ne porte aucun secret global. Scan de l'arbre de travail effectué
(chaînes de connexion, clés de compte de stockage, SAS, clés privées, adresses e-mail) : aucune
correspondance, ce qui écarte la pénalité de −2 points.

**24/11/2026 — Modèle 1.0.0 entraîné, section 4.1 terminée.** HistGradientBoostingRegressor,
cible en logarithme, découpage temporel 1990-2009 / 2010-2013, graine 42.
RMSE 23 118 contre 61 468 pour la référence naïve, MAE 12 246 contre 36 357,
R² 0.9411 contre 0.5835 — soit 66 % d'erreur absolue en moins. Les deux
contraintes de l'énoncé sont tenues avec de larges marges : 0.531 Mo pour une limite de
100 Mo, et 28.2 ms d'inférence à froid pour une limite de 1 s.

**24/11/2026 — Version du jeu de données épinglée.** `train.py` demande
`patelris/crop-yield-prediction-dataset/versions/7` et non la dernière version. Avec « latest »,
une republication par l'auteur ferait varier les métriques du README sans qu'aucune ligne de code
n'ait changé. L'énoncé exige un script reproductible.

**24/11/2026 — Reproductibilité vérifiée, pas supposée.** Deux exécutions successives produisent
un `model-1.0.0.joblib` de même empreinte MD5 et des métriques identiques. Le temps d'inférence,
lui, varie d'une exécution à l'autre selon la charge de la machine (28.2 ms relevés après
une première mesure à 5,73 ms) : les deux restent deux ordres de grandeur sous la limite.

**24/11/2026 — Deux fragilités attendues qui ne se déclenchent pas sur ces données.** Vérification
faite : dans `yield_df.csv` la pluviométrie est déjà numérique (contrairement au `rainfall.csv`
source), et les 10 cultures du jeu de test sont toutes présentes dans l'entraînement. Les deux
garde-fous ont été conservés — conversion numérique explicite et repli de la référence naïve sur
la moyenne globale — car ils ne coûtent rien et protègent d'une évolution du jeu de données. En
revanche un cas réel existe : **le Soudan apparaît dans le test sans être dans l'entraînement**.
L'encodeur le traduit en NaN, que HistGradientBoosting traite nativement comme une valeur
manquante.

**24/11/2026 — Licence du jeu de données.** World Bank Dataset Terms of Use, relevée sur la fiche
Kaggle. Citée dans le README avec les sources d'origine FAO et Banque mondiale, comme l'exige la
section 4.1.

**24/11/2026 — Cible en logarithme : décision arbitrée, pas supposée.** Les deux variantes ont
été entraînées et comparées (`model/compare_cible.py`). Résultat contre-intuitif : **la cible
brute donne une meilleure erreur globale** (RMSE 20 102 contre 23 118). Mais l'erreur globale en
hg/ha est dominée par les cultures à fort rendement. En erreur relative par culture, le
logarithme gagne sur 8 cultures sur 10 — le sorgho passe de 39,3 % à 24,4 % — et les deux qui se
dégradent, ignames et pomme de terre, perdent moins d'un point. Décision : garder le logarithme,
un modèle exploitable sur les dix cultures valant mieux qu'un spécialiste des gros rendements.
Les deux variantes écrasent de toute façon la référence naïve, donc la section 4.1 est
satisfaite dans les deux cas. Tableau complet dans la section 3 du README.

**24/11/2026 — Image Docker : 816 Mo au premier essai, pour une limite de 500 Mo.** Mesures
avant d'agir : la couche du venv pesait 483 Mo, dont 205 Mo de bibliothèques natives, 100 Mo de
suites de tests et 13 Mo de pip. Quatre réductions appliquées dans l'étape de construction —
suppression des répertoires `tests`, `strip --strip-unneeded` sur les `.so`, `uvicorn` sans
l'extra `[standard]`, retrait de pip/setuptools/wheel, `pip install --no-compile`. Résultat :
387 Mo de système de fichiers, 411 Mo de couches, 112 Mo compressés.

**24/11/2026 — `docker images` donne une taille trompeuse, à savoir pour la soutenance.** La
commande affiche 522 Mo, ce qui ferait croire à un dépassement. Le magasin containerd de Docker
Desktop additionne les couches décompressées et les blobs compressés : 411 + 112 = 523. Vérifié
par une mesure indépendante, `du` à l'intérieur du conteneur, qui donne 387 Mo. Les trois chiffres
sont documentés dans le README pour couper court à l'objection.

**24/11/2026 — `/metrics` comptait mal les appels.** Première version : le compteur était
incrémenté dans la fonction `predict`, donc un rejet 422 n'apparaissait jamais, Pydantic validant
avant l'entrée dans la fonction. Or l'énoncé demande le nombre d'appels, et les 422 sont
précisément le trafic qui révèle les fichiers empoisonnés. Corrigé par un middleware HTTP qui
compte tous les appels à `/predict` et distingue les erreurs. Un test couvre le cas.

**24/11/2026 — Le chargement du modèle prend 1,5 s en conteneur, pas 11 ms.** Les 11 ms mesurés
par `train.py` correspondent à un processus déjà chaud et un fichier en cache. À froid dans le
conteneur, c'est 1 511 ms. D'où `--start-period=20s` sur le `HEALTHCHECK`, et c'est la valeur à
retenir pour la sonde readiness de Container Apps : une sonde trop impatiente redémarrerait le
conteneur en boucle. L'inférence, elle, reste à 82 ms au premier appel et 3,8 ms ensuite, très
loin de la limite d'une seconde.

**24/11/2026 — Limite assumée du découpage temporel, visible sur un vrai lot.** La pomme de terre
albanaise est sous-estimée de 31 à 34 % sur 2010 et 2011 : son rendement a fortement progressé
après 2009, et le modèle n'a appris que jusqu'à cette année-là. Un découpage aléatoire masquerait
ce défaut. C'est le prix de l'honnêteté de l'évaluation, et un bon sujet de question en soutenance.

**24/11/2026 — Identité Git absente, et commits non rattachés au compte.** Le commit de la
section 4.2 a d'abord échoué : `impossible de détecter automatiquement l'adresse
('mac@Mac.(none)' trouvé)`. Les trois commits précédents utilisaient une identité dérivée du nom
de la machine (`mac@TABLET-VPETFEUC...`, `mac@Mac-de-Leticia.local`), que GitHub ne rattache à
aucun compte : l'onglet Contributors n'en voyait qu'un sur quatre. Identité posée **localement au
dépôt** (pas en global) avec l'adresse noreply GitHub, qui rattache les commits au compte sans
publier d'adresse réelle sur un dépôt public. Les 4 commits ont ensuite été réattribués par
`filter-branch` et force-poussés avec `--force-with-lease`, après sauvegarde locale et
vérification arbre par arbre qu'aucun contenu ne changeait. Les dates d'origine sont préservées.

**24/11/2026 — CI verte à la première exécution.** `ci.yml` : job `qualite` (ruff sur `api/` et
`model/`, 12 tests pytest), puis job `image` (construction, trois contrôles, publication sur
GHCR). L'image est construite avec `load` et non `push` : elle n'est publiée qu'après validation.
Étiquetée avec la version et le SHA du commit. Aucun secret, le `GITHUB_TOKEN` de la plateforme
suffit.

**24/11/2026 — Le contrôle de taille mesurait la mauvaise grandeur.** Première version fondée sur
`docker image inspect .Size`, qui renvoie la taille du contenu **compressé** : 113 Mo pour cette
image, alors que son système de fichiers fait 348 Mo sur le runner. Un seuil appliqué à ce chiffre
aurait laissé passer une image de 600 Mo décompressée sans rien signaler. Le contrôle porte
désormais sur le système de fichiers réel, mesuré par `du` dans le conteneur, et les deux chiffres
figurent dans le résumé de l'exécution.

**24/11/2026 — Versions d'actions obsolètes.** Celles écrites de mémoire (`checkout@v4`,
`setup-python@v5`, `docker/*@v3` et `@v6`) déclenchaient l'avertissement de dépréciation de
Node 20. Mise à jour vers les majeures actuelles, relevées par l'API GitHub plutôt que supposées :
`checkout@v7`, `setup-python@v7`, `setup-buildx-action@v4`, `login-action@v4`,
`build-push-action@v7`. Plus aucune annotation.

**24/11/2026 — Écart de taille d'image entre les deux architectures.** 387 Mo en local (Mac,
arm64) contre 348 Mo sur le runner (Ubuntu, amd64) : les roues scientifiques compilées pour arm64
sont plus volumineuses. Les deux passent largement sous les 500 Mo.

**24/11/2026 — Le paquet GHCR est privé, à corriger avant le déploiement.** Vérifié par une
requête anonyme au registre, qui est exactement ce que fera Container Apps : HTTP 404. L'énoncé
prévoit les deux cas — image publique tirée sans identifiants, ou image privée avec
`--registry-server ghcr.io` et un jeton en lecture seule stocké comme secret Container Apps. Le
plus simple est de passer le paquet en public depuis ses *Package settings*.

**24/11/2026 — Le paquet GHCR n'était relié à aucun dépôt.** Le Dockerfile ne contenait aucun
`LABEL`, donc pas de `org.opencontainers.image.source`. Conséquence : le paquet n'apparaissait pas
dans l'onglet *Packages* du dépôt et sa page n'affichait aucun lien vers le code — un correcteur
ne l'aurait trouvé qu'en fouillant le profil. Labels OCI ajoutés, dont `revision` renseigné depuis
`github.sha` pour qu'une image récupérée du registre dise de quel commit elle vient. L'`ARG` est
placé après les `COPY` : il change à chaque commit et invaliderait sinon le cache de la couche
lourde du venv. Une étape de CI vérifie désormais les deux labels.

**24/11/2026 — Paquet GHCR public, déploiement débloqué.** Vérifié par une requête anonyme au
registre plutôt que dans l'interface, puisque c'est ce que fera Container Apps : manifeste en
HTTP 200, 6 étiquettes listables, 114 Mo distribués sur 10 couches, utilisateur `apiuser`. Les
cinq labels OCI sont présents sur l'image publiée, `revision` portant bien le SHA du commit.
Container Apps pourra donc tirer l'image sans identifiant, ce qui évite le secret de registre
qu'imposerait un paquet privé.

**24/11/2026 — À savoir : la visibilité d'un paquet GHCR n'est pas modifiable par API.** Ni
endpoint REST, ni commande `gh`. Chercher une automatisation est une perte de temps : c'est une
opération d'interface web, *Package settings* → *Danger Zone* → *Change visibility*, avec
confirmation par la frappe du nom du paquet.

**24/11/2026 — AADSTS700213, et la cause que l'énoncé ne donne pas.** Premier déploiement
approuvé par @hibabouchaala, donc la porte fonctionne. Mais `azure/login` a échoué avec le sujet
réellement présenté par GitHub :
`repo:leticiaBen@93777455/pipeline-ml-azure-crop-yield@1469854412:environment:production`.
GitHub y insère désormais les **identifiants numériques** du compte et du dépôt, pas seulement
leurs noms. La forme donnée par la section 6 de l'énoncé,
`repo:<compte>/<depot>:environment:production`, ne correspond plus. Une seconde identification
fédérée a été créée avec le sujet exact lu dans le message d'erreur. Les deux coexistent, ce qui
couvre les deux formats. Leçon : ne pas deviner le sujet, le lire dans l'erreur.

**24/11/2026 — GHCR répond 404 là où 406 serait attendu.** Ma vérification d'existence d'image
échouait alors que l'image était publiée. Isolé par comparaison de quatre requêtes ne variant que
par l'en-tête `Accept` : avec les 2 types que j'avais mis, 404 ; avec les 4 types de mon test
local, 200. Le manifeste est de type `application/vnd.oci.image.manifest.v1+json`, précisément
celui que j'omettais. Remplacé par `docker manifest inspect`, qui négocie lui-même les types.
Leçon : ne pas écrire un client de registre à la main quand l'outil existe.

**24/11/2026 — Déployer par étiquette mutable ne fonctionne pas.** La révision active tournait
encore sur l'image `:1.0.0` figée à la création de l'application, sans le champ `commit` ajouté
depuis. Container Apps ne retire pas une image dont l'étiquette n'a pas changé. C'est la raison
pour laquelle `deploy.yml` déploie par SHA : chaque commit produit une étiquette neuve, donc une
nouvelle révision et un vrai `pull`.

**25/11/2026 — Déploiement réussi, chaîne complète vérifiée.** Commit `4bfdebb`, approuvé par
@NourMontacer01 — un membre autre que l'autrice, `prevent_self_review` faisant son travail. Les
sept étapes du workflow en succès. `GET /version` renvoie exactement le SHA déployé, et c'est le
workflow lui-même qui le vérifie : il échoue si l'API sert encore une version antérieure. La
section 4.6 est remplie, et son « Terminé quand » est une assertion automatique, pas une
affirmation.

Il a fallu trois tentatives, chacune révélant un défaut réel : vérification d'image bricolée,
puis sujet OIDC immuable, puis succès. Les deux premiers sont documentés dans le tableau des
restrictions du README.

**25/11/2026 — Encodage Base64 des messages de file : le bug le plus trompeur du projet.** Le
premier dépôt valide n'a rien produit dans `output/`, et le message est parti en file poison en
**6 secondes** — cinq tentatives — **sans qu'une seule trace du worker n'existe**. Tout orientait
vers un problème de droits ou de réseau.

La cause était dans la configuration que l'hôte journalise à son démarrage :
`QueuesOptions { ... "MessageEncoding": "Base64" }`. Le déclencheur de file du runtime Functions
attend du Base64, alors que le SDK `azure-storage-queue` n'encode rien par défaut. Le message
partait donc en texte brut, la liaison échouait **avant** d'entrer dans le code utilisateur, et
c'est exactement pourquoi aucune trace n'apparaissait. Corrigé par `TextBase64EncodePolicy` et
`TextBase64DecodePolicy` sur le client de file, avec deux tests dédiés.

Preuve visible du correctif : la file poison contient maintenant deux messages, `batch_001.csv` en
texte brut (l'échec) et `pluie_negative.csv` en Base64 (le chemin voulu).

Leçon : quand un message échoue sans laisser de trace applicative, c'est que l'échec est **avant**
le code. Chercher dans la configuration de l'hôte, pas dans la logique métier.

**25/11/2026 — Les trois chemins sont éprouvés.** Valide : `batch_002.csv` traité en 509 ms,
25 lignes, document Cosmos écrit, visible dans `/api/recent`. Invalide : `colonne_manquante.csv`
copié dans `rejected/` avec le motif « colonnes manquantes: avg_temp », posé à la fois dans un
fichier `.motif.json` et en métadonnée du blob. Empoisonné : `pluie_negative.csv` refusé par l'API
en 422, cinq tentatives espacées de 30 secondes, puis file poison.

**25/11/2026 — L'idempotence est visible dans les traces.** Les cinq tentatives sur
`pluie_negative.csv` portent le même identifiant `ffcf9ebe79e088f8c5914fed0ed9b278`, dérivé de
`sha256(nom du blob + ETag)`. Il ne dépend pas du nombre de tentatives : rejouer un message ne
crée donc aucun doublon, ni dans `output/` grâce à l'`overwrite`, ni dans Cosmos grâce à l'upsert.
C'est une démonstration bien plus convaincante qu'une affirmation dans le README.

**25/11/2026 — Moindre privilège de l'identité de la Function App.** Deux rôles Azure RBAC
(`Storage Blob Data Owner`, `Storage Queue Data Contributor`) limités au **seul compte de
stockage**, et `Cosmos DB Built-in Data Contributor` sur le compte Cosmos. Zéro attribution au
niveau du groupe de ressources ou de l'abonnement, aucun rôle permettant d'attribuer des rôles.
À noter : le rôle Cosmos n'est **pas** un rôle Azure RBAC et passe par
`az cosmosdb sql role assignment create`, une commande distincte — confusion classique.

**25/11/2026 — `deploy.yml` ne déployait que la moitié du système.** Constat fait en relisant
l'énoncé : la section 4.6 demande « mise à jour de Container Apps, **puis déploiement de la
Function App** ». Le code des trois fonctions tournait bien en production, mais déployé à la main
par zip, pas par le pipeline. En l'état, une modification de `function_app.py` aurait passé la CI
au vert et le déploiement se serait dit réussi sans jamais atteindre Azure — un piège silencieux,
et exactement ce qu'un correcteur peut tester en direct.

Quatre étapes ajoutées : construction du paquet, déploiement, **vérification que les trois
fonctions sont indexées**, et fumée sur `/api/recent`. La vérification d'indexation n'est pas du
zèle : c'est précisément le symptôme rencontré avec le paramètre `req`, où le déploiement se
déclarait réussi en laissant l'application muette.

**25/11/2026 — Deuxième piège de `workflow_run`, après celui du SHA.** Le déploiement a échoué sur
`cp: cannot stat 'functions/function_app.py'`. Le job `deploy` n'avait **aucune** étape de
`checkout` : ses étapes d'origine n'appelaient que `az` et `curl`, le dépôt n'était donc jamais
récupéré. Le constat rassurant : Container Apps avait été mis à jour et vérifié avant l'échec, la
production n'a pas été laissée dans un état incohérent.

Le `checkout` ajouté porte un `ref:` **explicite** sur `workflow_run.head_sha`. Sans lui,
`actions/checkout` récupère la pointe de la branche par défaut et non le commit déclencheur :
on empaquetterait un code différent de celui qu'on vient de vérifier, sans qu'aucune erreur
n'apparaisse. C'est le même piège que `github.sha`, sous un autre déguisement. Un garde-fou
compare maintenant `git rev-parse HEAD` au SHA attendu et fait échouer le job en cas d'écart.

**25/11/2026 — Deux bugs que seul un navigateur révèle.** La page a été ouverte et regardée, pas
seulement déployée.

L'**empreinte SRI de Chart.js** avait été écrite de mémoire, et elle était fausse. Le navigateur
refusait le script : la page s'affichait avec ses tuiles et son tableau, mais **sans aucun
graphique**, et sans erreur visible ailleurs que dans la console. Recalculée sur le fichier réel
avec `openssl dgst -sha512 | base64`. Règle à retenir : une empreinte SRI se calcule, elle ne se
recopie jamais de mémoire.

L'**attribut `hidden` neutralisé par `display: flex`**. `hidden` ne pose `display: none` que via
la feuille du navigateur ; une règle d'auteur l'emporte. Le message « en attente d'un lot traité »
s'affichait par-dessus un graphique qui avait des données. Corrigé par
`[hidden] { display: none !important; }`.

Aucun test automatique n'aurait révélé l'un ou l'autre.

**25/11/2026 — CORS à deux niveaux.** L'hôte Functions intercepte les requêtes `OPTIONS` et y
répond depuis sa propre configuration CORS, sans appeler la fonction : les en-têtes posés dans le
code ne suffisent pas pour un pré-vol. `az functionapp cors add` a été configuré avec l'origine du
site, et elle seule. Sans incidence ici — un `GET` simple n'est pas pré-volé — mais le bug serait
apparu dès l'ajout d'un en-tête personnalisé.

**25/11/2026 — Agrégat par culture calculé par le worker.** Le document Cosmos porte désormais un
champ `perItem` : moyennes prédites et réelles par culture. Agrégé côté worker plutôt que dans la
page, parce que celle-ci n'a accès qu'à `/api/recent` et que faire traverser les 25 lignes de
chaque lot au navigateur gonflerait les documents pour rien. Une culture sans rendement réel donne
`None` et non `0`, sinon le graphique afficherait un écart fictif de 100 %.

**25/11/2026 — Fatigue d'approbation : un commit de README mobilisait l'équipe.** Chaque push sur
`main` mettait un déploiement en attente, y compris pour une capture d'écran ou une correction de
texte. Avec les sections 4.5 et 4.7 à venir, qui produiront surtout de la documentation, c'était
intenable.

`deploy.yml` est passé à deux jobs. `decider` compare le commit à son parent et décide ; `deploy`,
qui porte l'environnement `production`, n'est **même pas créé** si rien de déployable n'a changé —
donc aucune approbation n'est demandée. Le filtre retient `api/`, `model/`, `functions/` et
`deploy.yml`, en excluant les `*.md`, puisque le `.dockerignore` exclut déjà le Markdown du
contexte de construction.

Contrepartie assumée : après un commit de documentation, `GET /version` renvoie un commit
antérieur à `HEAD`. Le critère de la section 4.6 reste satisfait — un commit de **code** met bien
à jour la production — et le résumé d'exécution du workflow l'explique noir sur blanc, pour qu'un
correcteur ne prenne pas l'écart pour un défaut.

**28/11/2026 — Une heure perdue sur un défaut de la CLI, pas du projet.** Mes requêtes ne
renvoyaient rien et j'ai cru que la télémétrie était morte, voire que le plafond de 0,2 Go/jour
avait coupé l'ingestion. Vérification faite, l'espace n'avait ingéré que 8,6 Mo le jour le plus
chargé. La cause : `az monitor app-insights query` applique un `--offset` de **1 heure par
défaut**, qui s'intersecte avec le filtre temporel de la requête. Un `ago(5d)` dans le KQL ne
sert à rien sans `--offset 5d`. Avec la bonne fenêtre, tout était là depuis le début, y compris
les deux métriques personnalisées.

**28/11/2026 — L'alerte est déclenchée par le vrai chemin d'échec du projet.** Seuil fixé à
`Count > 3` sur les exceptions, fenêtre de 15 min. Ce n'est pas arbitraire : un fichier empoisonné
produit exactement 5 exceptions, le worker réessayant 5 fois. Déclenchée en déposant
`poison_alerte.csv` dans `input/` — 7 exceptions relevées sur la fenêtre, et la cause vérifiée
dans les détails : `ValueError: poison_alerte.csv ligne 1 refusee par l'API (422)`. Les quatre
essais portaient le même identifiant d'idempotence `af981177…`, et le message a fini en file
poison. Rien n'a été simulé.

**28/11/2026 — L'API s'appelait « unknown_service:python ».** La requête 3 l'a rendu visible : la
télémétrie de l'API n'était attachée à aucun nom de service, ce qui rend les requêtes illisibles
dès qu'on croise plusieurs composants. `OTEL_SERVICE_NAME=api-cropyield` ajouté à `deploy.yml` et
à `infra/02-api.yaml`.

**29/11/2026 — L'alerte s'était bien déclenchée, le portail la cachait.** La liste des alertes
affichait « Aucune alerte trouvée » sur 24 h, puis sur 7 jours. Deux filtres s'additionnaient :
la fenêtre temporelle par défaut de 24 h, et surtout **« Condition d'alerte : Déclenché »**,
actif par défaut et replié sous « Plus (2) ». Notre alerte étant passée à *Résolu* une fois les
exceptions sorties de la fenêtre, elle disparaissait de la vue. Une fois ce filtre retiré :
`alerte-erreurs-pipeline`, gravité 2, déclenchée le 28/11 à 21:32. À savoir le jour de la
soutenance, pour ne pas chercher en direct.

**29/11/2026 — Coût réel : 0,0374 €.** Container Apps 0,0197, Storage 0,0127, Azure Monitor
0,0050, tout le reste à zéro grâce aux offres gratuites. Soit **0,13 %** de l'enveloppe de 25 $.
Le choix de GitHub Container Registry plutôt qu'un ACR Basic à 0,17 $/jour explique à lui seul un
écart de ≈2,50 $ sur 15 jours — plus de soixante fois le coût total du projet.

**29/11/2026 — Le filtre par étiquette dans Cost Analysis ne fonctionne pas, et c'est normal.**
L'énoncé demande une capture « filtrée sur l'étiquette `projet=dscc` ». Azure **ne propage pas**
les étiquettes d'un groupe de ressources aux enregistrements de coût : seules celles posées sur
chaque ressource individuelle y apparaissent, et le filtre renvoie « Aucun élément trouvé ». La
capture est donc faite sur le périmètre du groupe, strictement équivalent ici, et la nuance est
expliquée dans le rapport. Étiqueter les ressources a posteriori ne réétiquetterait pas les coûts
déjà enregistrés.

## Prochaines étapes

- Tourner la vidéo : les 13 plans de `docs/video.md` sont tous filmables désormais.
- Répartir les parties entre les 5 membres (colonne vide dans le README) et confirmer l'effectif.
- Après la soutenance : `az group delete`, puis captures de `az group exists` et `az group list`.
- Capture d'écran des réplicas revenus à 0 (section 4.2), après un temps sans trafic.
- Répartir les parties entre les 5 membres et confirmer l'effectif auprès de l'enseignante.
