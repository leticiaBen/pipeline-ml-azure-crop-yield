# Script de narration — livrable L5

**5 minutes maximum.** Le texte ci-dessous se lit tel quel. Chaque bloc indique ce qui est à
l'écran, qui parle, et les mots exacts. Le minutage est indicatif : vise **4 min 30** pour garder
de la marge.

Réglages : 1920 × 1080, zoom du navigateur à 125 %, notifications coupées, un seul écran partagé.

---

## 0:00 — 0:20 · Le dépôt *(membre 1)*

**À l'écran** : la page d'accueil du dépôt GitHub, on fait défiler lentement le README jusqu'au
schéma d'architecture.

> « Pipeline de Machine Learning événementiel sur Azure. Un fichier CSV déposé dans Blob Storage
> est validé, mis en file d'attente, envoyé à une API de prédiction conteneurisée, puis le
> résultat est stocké et affiché dans un tableau de bord. Voici l'architecture : trois chemins
> possibles, le chemin nominal, le rejet, et l'échec qui part en file poison. Nous allons les
> montrer tous les trois. »

---

## 0:20 — 0:55 · La porte d'approbation *(membre 2, qui n'est pas l'auteur du commit)*

**À l'écran** : onglet Actions, l'exécution `Deploy` en statut **Waiting**. On montre la liste des
relecteurs, puis on clique **Approve and deploy**.

> « Le déploiement vers Azure ne part pas tout seul. Il attend l'approbation d'un membre de
> l'équipe, et pas n'importe lequel : l'auto-approbation est désactivée, donc l'auteur du commit
> ne peut pas valider son propre déploiement. C'est moi qui approuve, et ce n'est pas moi qui ai
> écrit ce code. »

*Cliquer sur Approve and deploy.*

> « Le job reprend. »

---

## 0:55 — 1:25 · Le déploiement *(membre 2)*

**À l'écran** : les étapes du job qui défilent et passent au vert.

> « Connexion à Azure par OIDC, avec une identité managée : aucun mot de passe, aucune clé, aucun
> secret Azure dans GitHub. Les trois seuls secrets sont des identifiants non sensibles, et ils
> sont portés par l'environnement, pas par le dépôt.
>
> Le workflow vérifie d'abord que l'image existe sur le registre, met à jour Container Apps, puis
> contrôle que `GET /version` renvoie bien le commit qu'on vient de déployer. Il déploie ensuite
> la Function App et vérifie que les trois fonctions sont indexées — parce qu'un déploiement peut
> réussir en laissant l'application muette, ça nous est arrivé. »

---

## 1:25 — 1:55 · L'API en production *(membre 3)*

**À l'écran** : terminal, commandes préparées dans `docs/video-commandes.sh`.

> « L'API est publique. Premier appel après une période creuse : il va attendre une dizaine de
> secondes. »

*Lancer `curl $API/health`. Laisser l'attente se voir.*

> « Cette attente, c'est la preuve que l'application était descendue à zéro réplica. Elle ne
> coûtait rien. Le modèle met neuf secondes à se charger sur un quart de vCPU. »

*Lancer `/version` puis `/predict`.*

> « La version servie correspond au commit qu'on vient d'approuver. Et une prédiction : 410 000
> hectogrammes par hectare pour de la pomme de terre en France, en quelques millisecondes. »

---

## 1:55 — 2:10 · Le rejet par l'API *(membre 3)*

**À l'écran** : la commande avec une pluviométrie négative.

> « Maintenant une pluviométrie de moins 500 millimètres. Physiquement impossible. »

*Lancer la commande. Montrer le **422**.*

> « La validation Pydantic la refuse. Retenez ce 422, il va revenir. »

---

## 2:10 — 2:40 · Le dépôt d'un fichier valide *(membre 4)*

**À l'écran** : le portail Azure, conteneur `input/`, on téléverse `samples/valid/batch_005.csv`.
Puis on bascule sur `output/` et on rafraîchit.

> « Je dépose un lot de 25 relevés. Event Grid détecte la création du blob et déclenche le
> dispatcher, qui vérifie l'extension, la taille et le schéma, puis publie un message dans la
> file. Le worker consomme ce message, appelle l'API pour chaque ligne, et écrit le résultat. »

*Rafraîchir `output/` jusqu'à voir le fichier apparaître.*

> « Moins d'une minute, sans aucune action de notre part. »

---

## 2:40 — 3:00 · Le fichier invalide *(membre 4)*

**À l'écran** : téléverser `samples/invalid/colonne_manquante.csv`, puis ouvrir `rejected/`.

> « Même chose avec un fichier auquel il manque une colonne. Le dispatcher le refuse et le copie
> dans `rejected/`, avec le motif. »

*Ouvrir le fichier `.motif.json`.*

> « Colonnes manquantes : avg_temp. Le motif est posé à la fois dans ce fichier et en métadonnée
> du blob. »

---

## 3:00 — 3:25 · Le fichier empoisonné *(membre 4)*

**À l'écran** : téléverser `samples/poison/pluie_negative.csv`, puis la file `-poison`.

> « Ce fichier-là passe le dispatcher : son schéma est correct. C'est l'API qui le refuse, avec le
> 422 de tout à l'heure. Le worker réessaie cinq fois, à trente secondes d'intervalle, puis le
> runtime déplace le message dans la file poison. »

*Montrer le message dans `inference-requests-poison`.*

> « Et les cinq tentatives portent le même identifiant d'idempotence : rejouer un message ne crée
> jamais de doublon. »

---

## 3:25 — 3:50 · Le tableau de bord *(membre 5)*

**À l'écran** : le site statique, qu'on laisse se rafraîchir.

> « Le tableau de bord est une page statique hébergée dans le conteneur `$web` du compte de
> stockage. Il interroge une fonction HTTP dont le CORS est limité à l'origine de ce site, et se
> rafraîchit toutes les trente secondes. »

*Montrer le lot qui vient d'être déposé apparaître dans le tableau.*

> « Le lot qu'on vient de déposer est là. Prédit contre réel par lot, et rendement moyen par
> culture. »

---

## 3:50 — 4:20 · L'observabilité *(membre 5)*

**À l'écran** : Application Insights → Logs, les trois requêtes préparées.

> « Deux métriques personnalisées : le nombre d'inférences et la latence du modèle. Trois requêtes
> KQL. »

*Exécuter la première, puis la troisième.*

> « Les inférences par heure. Et la répartition des codes HTTP : on y voit les 422, c'est-à-dire
> les fichiers empoisonnés rendus visibles dans la télémétrie. »

*Aller dans Alertes. **Retirer le filtre « Condition d'alerte : Déclenché »**.*

> « Et l'alerte. Seuil : plus de trois exceptions en quinze minutes. Ce n'est pas arbitraire : un
> fichier empoisonné en produit exactement cinq. Elle s'est déclenchée toute seule quand on a
> déposé le fichier, par le chemin d'échec prévu du projet. »

---

## 4:20 — 4:40 · Les coûts *(membre 1)*

**À l'écran** : Cost Analysis sur le groupe de ressources.

> « Quatre centimes. Pour une enveloppe autorisée de vingt-cinq dollars. Le budget et ses trois
> alertes sont en place et n'ont jamais été déclenchés.
>
> La décision qui explique ce chiffre : nous publions l'image sur GitHub Container Registry, qui
> est gratuit, plutôt que sur un registre Azure à dix-sept centimes par jour. À lui seul, ce choix
> représente deux euros cinquante sur quinze jours — soixante fois le coût total du projet. »

---

## 4:40 — 4:55 · Clôture *(membre 1)*

**À l'écran** : retour sur le README, section 8, le tableau des restrictions.

> « Nous avons documenté douze restrictions du compte Azure for Students rencontrées en chemin,
> chacune avec sa cause réelle et sa correction. Certaines ne figurent dans aucun tutoriel : le
> sujet OIDC qui contient désormais des identifiants numériques, l'encodage Base64 attendu par le
> déclencheur de file, ou le 404 trompeur du registre. Merci. »

---

## Trois pièges de tournage

**Ne coupe pas pendant le démarrage à froid.** Les dix secondes d'attente sont un argument, pas un
défaut. Commente-les.

**L'ordre des plans 4 et 6 est contraint.** Pour montrer les réplicas à zéro, il faut ne pas
toucher à l'API pendant plusieurs minutes. Filme les `curl`, va tourner autre chose, reviens.

**Ne montre jamais** la chaîne de connexion Application Insights, les clés du compte de stockage,
ni la page des secrets GitHub. Un secret à l'image coûte deux points, même flouté après coup.
