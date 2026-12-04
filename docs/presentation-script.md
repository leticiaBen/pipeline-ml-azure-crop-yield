# Présentation du projet — conduite et narration

Fichier : `docs/presentation.mp4` — 1920 × 1080, 30 i/s, **7 min 44 s**, 6,5 Mo, piste audio
muette. Limite annoncée : 10 minutes.

Dix-sept diapositives. Quatre lignes par écran au maximum, une idée par écran. Cinq écrans
montrent du réel — le schéma, les deux relevés du terminal, le tableau de bord, l'alerte et le
coût — le reste est en diapositives.

Enchaînement : le projet, la problématique, les données, le modèle et sa construction, les
résultats, pourquoi un pipeline, l'architecture, la démarche Azure, ce qui se passe à l'exécution,
le coût, la conclusion.

## Conduite

| Entrée | Sortie | Diapositive |
|---|---|---|
| 0:00 | 0:10 | Titre |
| 0:10 | 0:34 | Le projet en une phrase |
| 0:34 | 1:04 | La problématique |
| 1:04 | 1:30 | Les données |
| 1:30 | 2:08 | Comment nous avons construit le modèle |
| 2:08 | 2:38 | Ce que le modèle apporte |
| 2:38 | 3:04 | Pourquoi un pipeline, et pas un script |
| 3:04 | 3:42 | L'architecture |
| 3:42 | 4:22 | La démarche sur Azure |
| 4:22 | 4:50 | Quand le fichier est bon |
| 4:50 | 5:18 | Quand le fichier est mauvais |
| 5:18 | 5:48 | Le prix de la sobriété |
| 5:48 | 6:14 | Le tableau de bord |
| 6:14 | 6:40 | L'alerte |
| 6:40 | 7:04 | Le coût |
| 7:04 | 7:34 | Ce que nous retenons |
| 7:34 | 7:44 | Merci |

## Narration

Environ 2,3 mots par seconde. Chaque bloc tient dans la durée de sa diapositive.

**0:00 — Titre**
> Prédire le rendement agricole, avec un pipeline de Machine Learning sur Azure.

**0:10 — Le projet en une phrase**
> Le projet tient en une phrase. Un fichier de relevés agricoles est déposé dans le stockage, et
> quelques secondes plus tard le rendement prédit est écrit et affiché, sans que personne n'ait
> touché à quoi que ce soit entre les deux. Il y avait donc deux choses à construire : le modèle
> qui prédit, et la chaîne qui le met au travail toute seule.

**0:34 — La problématique**
> La vraie difficulté n'était pas de prédire. Un notebook sait le faire, une fois, sur un poste.
> Mais l'organisme agricole reçoit des fichiers plusieurs fois par jour, de sources qui ne se
> parlent pas. Il fallait donc que le simple dépôt d'un fichier suffise, que les fichiers mal
> formés soient écartés proprement au lieu de faire tomber la chaîne, et que tout cela tienne
> dans vingt-cinq dollars.

**1:04 — Les données**
> Nous avons utilisé un jeu de données public de la FAO, qui croise les rendements, la
> pluviométrie, les pesticides et la température. Vingt-cinq mille neuf cent trente-deux lignes,
> cent un pays, dix cultures, de mille neuf cent quatre-vingt-dix à deux mille treize. Nous
> entraînons sur les vingt premières années et nous testons sur les quatre dernières. La découpe
> est volontairement temporelle : mélanger les années reviendrait à apprendre le futur pour
> prédire le passé.

**1:30 — Comment nous avons construit le modèle**
> Nous avons procédé en quatre temps. D'abord une baseline, qui prédit simplement la moyenne du
> pays et de la culture : sans elle, on ne sait pas ce qu'un modèle doit battre. Ensuite le choix
> de l'algorithme : nous avons retenu le gradient boosting plutôt que la forêt aléatoire, parce
> qu'il est plus précis, plus rapide, et surtout beaucoup plus léger. Puis le traitement des
> variables : les pays et les cultures sont encodés comme des catégories, pas comme cent onze
> colonnes. Et enfin la cible : le modèle apprend sur le logarithme du rendement, pour ne pas
> ignorer les cultures à faible rendement.

**2:08 — Ce que le modèle apporte**
> Voici le résultat. L'erreur est divisée par deux virgule sept par rapport à la moyenne
> historique. Le modèle explique quatre-vingt-quatorze pour cent de la variance, contre
> cinquante-huit pour la baseline. Et une prédiction prend neuf millisecondes, très loin sous la
> seconde autorisée. Tout cela mesuré sur des années que le modèle n'a jamais vues.

**2:38 — Pourquoi un pipeline, et pas un script**
> On pourrait s'arrêter là et écrire un script. Mais un script, il faut le lancer : il faut
> quelqu'un, et il faut y penser. Un pipeline événementiel, lui, réagit au dépôt du fichier tout
> seul. Et quand un fichier est illisible, il l'écarte sans faire tomber le reste. C'est la
> différence entre un modèle qui existe et un modèle qui sert.

**3:04 — L'architecture**
> Voici comment c'est agencé. Le dépôt d'un fichier émet un événement. Event Grid le reçoit et
> appelle une première fonction, le dispatcher, qui vérifie le fichier. S'il est correct, un
> message part dans une file d'attente ; sinon le fichier est écarté avec son motif. Une seconde
> fonction, le worker, consomme la file, appelle l'API de prédiction, et écrit le résultat.
> Le point important : rien n'appelle l'API directement.

**3:42 — La démarche sur Azure**
> Côté Azure, nous avons procédé en cinq étapes. Choisir la région d'abord : sur les cinq
> autorisées par le compte étudiant, une seule offrait le plan dont nous avions besoin. Créer
> ensuite le socle par script, treize ressources, cinq scripts commentés et rejouables.
> Conteneuriser l'API, dans une image qui redescend à zéro réplica entre deux appels. Brancher
> l'événementiel, avec Event Grid, une file d'attente et une file poison pour les fichiers
> impossibles. Et enfin observer et plafonner : des traces, des métriques, une alerte, et un
> budget avec alarmes.

**4:22 — Quand le fichier est bon**
> Voici le relevé réel, pris ce matin. Je dépose un fichier. Je n'appelle pas l'API, le dépôt
> suffit. Six secondes plus tard, le résultat est écrit : vingt-cinq lignes, aucune erreur, et
> pour chacune la valeur réelle à côté de la valeur prédite.

**4:50 — Quand le fichier est mauvais**
> Et voici le cas inverse, avec un fichier auquel il manque une colonne. En quatre secondes il
> est déplacé dans le conteneur des rejets, accompagné d'un fichier qui dit exactement pourquoi.
> Rien n'est perdu, rien ne tombe, et le modèle n'a même pas été appelé.

**5:18 — Le prix de la sobriété**
> Un chiffre mérite d'être expliqué. Le même dépôt prend six secondes quand la chaîne est
> réveillée, et quatre-vingt-cinq secondes quand tout repart de zéro. Ce n'est pas une panne :
> c'est ce que coûte une infrastructure qui s'éteint quand personne ne s'en sert. Et c'est
> exactement ce qui ramène la facture à cinq centimes. C'est un choix, et nous l'assumons.

**5:48 — Le tableau de bord**
> Les résultats sont affichés sur une page servie directement par le stockage, alimentée par une
> troisième fonction qui lit la base. Trois lots traités, soixante-quinze lignes prédites, et
> neuf virgule sept pour cent d'écart moyen entre la prédiction et le relevé réel.

**6:14 — L'alerte**
> Une règle surveille les erreurs du pipeline. Elle s'est déclenchée en direct le trente novembre
> à dix heures dix-sept, quelques minutes après que nous ayons déposé délibérément un fichier
> illisible. Ce n'est pas une capture préparée à l'avance.

**6:40 — Le coût**
> Au total, cinq centimes consommés et six prévus en fin de mois, pour un budget de vingt-cinq
> euros. L'objectif de l'énoncé était de rester sous cinq dollars.

**7:04 — Ce que nous retenons**
> Trois choses. Un pipeline se débogue par ses traces et non par son code : nos pannes les plus
> coûteuses n'étaient visibles que dans Application Insights. La documentation d'un fournisseur
> vieillit plus vite que son API. Et le coût n'est pas une contrainte subie, c'est un choix
> d'architecture. Ensuite, nous ajouterions un environnement de staging et un suivi de la dérive
> du modèle dans le temps.

**7:34 — Merci**
> Merci de votre attention.

## Refaire le montage

Scripts dans `~/Desktop/CAPTURE/montage-soutenance/` : `simple.py` pour le style,
`content3.py` pour le contenu, `build3.sh` pour l'assemblage.
