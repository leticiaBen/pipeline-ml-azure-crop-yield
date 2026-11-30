# Montage de la vidéo de démonstration

Fichier : `docs/demonstration.mp4` — 1920 × 1080, 30 i/s, **3 min 53 s**, 6,2 Mo, piste audio
muette prête à recevoir la narration.

Le montage est assemblé à partir des enregistrements d'écran du 30 novembre 2026 (10 h 01 →
10 h 23) et des captures déjà versées dans `docs/captures/`. Chaque plan porte un titre en haut
et une légende en bas, pour que la vidéo se comprenne même sans le son.

## Conduite, plan par plan

| # | Entrée | Sortie | Plan | Source |
|---|--------|--------|------|--------|
| 1 | 0:00 | 0:07 | Carton de titre | généré |
| 2 | 0:07 | 0:16 | Sommaire | généré |
| 3 | 0:16 | 0:33 | Le dépôt | capture 10 h 01 |
| 4 | 0:33 | 0:46 | L'architecture | `docs/architecture.svg` |
| 5 | 0:46 | 0:58 | Le compte de stockage | capture 10 h 18 |
| 6 | 0:58 | 1:11 | Le tableau de bord | `docs/captures/tableau-de-bord.jpg` |
| 7 | 1:11 | 1:26 | Les deux files d'attente | capture 10 h 18 |
| 8 | 1:26 | 1:47 | La file d'attente poison | capture 10 h 19 |
| 9 | 1:47 | 2:13 | L'alerte | capture 10 h 19 |
| 10 | 2:13 | 2:24 | Les inférences, heure par heure | `docs/captures/kql-1-*.jpg` |
| 11 | 2:24 | 2:35 | Les fichiers les plus lents | `docs/captures/kql-2-*.jpg` |
| 12 | 2:35 | 2:47 | Les codes de réponse | `docs/captures/kql-3-*.jpg` |
| 13 | 2:47 | 3:02 | Les métriques, documentées | capture 10 h 20 |
| 14 | 3:02 | 3:16 | Le déploiement | capture 10 h 08 |
| 15 | 3:16 | 3:42 | Le coût | capture 10 h 20 |
| 16 | 3:42 | 3:53 | Bilan | généré |

## Narration à enregistrer

Le minutage est calé sur une diction calme, environ 2,3 mots par seconde. Chaque bloc tient
dans la durée de son plan.

**0:00 — Titre (7 s)**
> Pipeline de Machine Learning événementiel sur Azure, pour la prédiction du rendement agricole.
> Démonstration du 30 novembre.

**0:07 — Sommaire (9 s)**
> Je vais montrer le dépôt, l'architecture, le stockage et les files d'attente, l'alerte,
> les requêtes KQL, le déploiement, et le coût réel.

**0:16 — Le dépôt (17 s)**
> Le dépôt est public, vingt-huit commits, douze déploiements. Il y a un dossier par brique :
> `model` pour l'entraînement, `api` pour le service d'inférence, `functions` pour le dispatcher
> et le worker, `infra` pour les scripts de déploiement, et `web` pour le tableau de bord.

**0:33 — L'architecture (13 s)**
> Un dépôt de fichier dans le conteneur `input` déclenche Event Grid, qui écrit un message dans
> une file d'attente. Le worker consomme la file, appelle l'API, et écrit le résultat.
> Rien n'appelle l'API directement.

**0:46 — Le compte de stockage (12 s)**
> Un seul compte de stockage porte tout : les conteneurs d'entrée, de sortie et de rejet,
> le site statique qui sert le tableau de bord, et les deux files d'attente.

**0:58 — Le tableau de bord (13 s)**
> Le tableau de bord est une page statique, alimentée par la fonction `recent`.
> Trois lots traités, soixante-quinze lignes prédites, neuf virgule sept pour cent d'écart moyen
> entre la prédiction et le relevé réel.

**1:11 — Les deux files d'attente (15 s)**
> Deux files. La première, `inference-requests`, reçoit un message par fichier déposé.
> La seconde, suffixée `poison`, est la file de mise au rebut : mon code ne l'écrit jamais,
> c'est le runtime Functions qui y déplace les messages épuisés.

**1:26 — La file d'attente poison (21 s)**
> Quatre messages ont été mis de côté. Le dernier, `demo_poison.csv`, a été déposé à dix heures
> treize pendant la démonstration : un fichier volontairement illisible.
> Le worker l'a réessayé cinq fois, puis le runtime l'a écarté.
> C'est ce qui garantit que le pipeline ne boucle pas indéfiniment sur un fichier qu'il ne sait
> pas traiter.

**1:47 — L'alerte (26 s)**
> La règle s'appelle `alerte-erreurs-pipeline`. Elle surveille les erreurs remontées par
> Application Insights et se déclenche au-delà du seuil, en gravité deux.
> Ici, la condition d'alerte est passée à « Déclenché » le trente novembre à dix heures dix-sept.
> L'alerte s'est levée en direct, pendant la démonstration, dans les minutes qui ont suivi
> le dépôt du fichier poison. Ce n'est pas une capture préparée à l'avance.

**2:13 — Les inférences, heure par heure (11 s)**
> Première requête : le compteur `inferences_total`, agrégé par tranche d'une heure.
> Il monte par paliers — une inférence, puis deux, puis vingt-six, puis cinquante et une.

**2:24 — Les fichiers les plus lents (11 s)**
> Deuxième requête : les traces du worker, découpées pour en extraire le nom du fichier,
> le nombre de lignes et la durée. Entre trois cent quatre-vingt-onze et cinq cent neuf
> millisecondes pour vingt-cinq lignes.

**2:35 — Les codes de réponse (12 s)**
> Troisième requête : les appels par code de réponse. Mille cinquante-trois appels à `/health`
> par les sondes, vingt-huit prédictions acceptées, et quatorze refusées en quatre cent vingt-deux.
> La validation rejette la requête avant qu'elle n'atteigne le modèle.

**2:47 — Les métriques, documentées (15 s)**
> Les deux métriques personnalisées sont émises par l'API via la distribution Azure Monitor
> OpenTelemetry : `inferences_total`, un compteur, et `model_latency_ms`, un histogramme de
> la latence du modèle. Les trois requêtes et leurs variantes sont dans `docs/kql.md`.

**3:02 — Le déploiement (14 s)**
> Le déploiement numéro seize, réussi en six minutes quarante-neuf.
> Le premier job tranche en dix secondes : un commit qui ne touche que la documentation
> n'ouvre aucun déploiement. Le second attend l'approbation d'un coéquipier.

**3:16 — Le coût (26 s)**
> Cinq centimes consommés depuis le vingt-trois novembre, six centimes prévus en fin de mois,
> pour un budget fixé à vingt-cinq euros.
> Container Apps deux centimes, Azure Monitor deux centimes, le stockage le reste.
> L'application redescend à zéro réplica entre deux appels, et les fonctions sont sur un plan
> de consommation : c'est ce qui tient la facture à ce niveau.

**3:42 — Bilan (11 s)**
> Dépôt à résultat en dix secondes, rejet motivé en quatre secondes, file poison après cinq
> tentatives, alerte déclenchée en direct, et cinq centimes de facture. Merci.

## Ce que le montage ne montre pas

L'enregistrement d'écran n'a pas tourné en continu pendant la démonstration : il manque les
séquences de 10 h 03 à 10 h 08 et de 10 h 09 à 10 h 17. Les moments non filmés sont le dépôt du
fichier valide, l'apparition du résultat dans `output/`, le rejet dans `rejected/`, et la
navigation dans le tableau de bord en direct.

Ces quatre résultats sont établis autrement : les durées mesurées (10 s et 4 s) sont consignées
dans `docs/journal.md`, et le tableau de bord ainsi que les trois requêtes KQL sont dans
`docs/captures/`. Le carton de bilan les reprend explicitement.

Pour un tournage complet, `docs/video-script.md` garde le script d'origine en treize plans.
Enregistrer en **capture de fenêtre** (⌘⇧5 → « Capturer la fenêtre sélectionnée ») plutôt qu'en
plein écran : cela supprime d'emblée le dock, la barre de menus et la barre d'outils de capture.

## Refaire le montage

Le script d'assemblage est `build.sh` (non versionné, dans le répertoire de travail du montage).
Il recadre chaque source, l'ajuste dans une zone de 1920 × 800, puis superpose un habillage PNG
qui porte le titre et la légende. Les recadrages retenus :

| Source | Recadrage | Ce qu'il retire |
|--------|-----------|-----------------|
| Enregistrement plein écran (2940 × 1912) | `crop=2916:1170:12:490` | barre de menus, onglets, barre d'adresse, bandeau d'automatisation, barre de capture, dock |
| Capture de fenêtre (3158 × 1900) | `crop=2930:1502:114:255` | bordure de fenêtre, onglets, barre d'adresse |
| Captures KQL (1250 × 591) | `crop=1250:555:0:36` | en-tête Azure, qui porte l'adresse de connexion |
