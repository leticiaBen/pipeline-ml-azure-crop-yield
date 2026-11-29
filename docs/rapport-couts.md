# Rapport de coûts — livrable L3

Projet : pipeline de ML événementiel sur Azure — ECE Paris, *Systèmes distribués et IA*.
Abonnement d'intégration : Azure for Students de [@leticiaBen](https://github.com/leticiaBen).
Groupe de ressources : `rg-projet-cropyield`, étiqueté `projet=dscc` et `equipe=cropyield`.

## Estimation initiale

Reprise du tableau de la section 5 de l'énoncé, adaptée aux choix réellement faits :

| Service | Offre gratuite mensuelle | Estimation sur 15 jours |
|---|---|---|
| Functions Flex Consumption | 250 000 exécutions, 100 000 Go-s | 0 $ |
| Container Apps (Consumption) | 180 000 vCPU-s, 2 M requêtes ; 0 $ à 0 réplica | 0 $ |
| Event Grid | 100 000 opérations | 0 $ |
| Stockage (Blob, file, `$web`) | — | < 0,20 $ |
| Cosmos DB Free Tier | 1 000 RU/s et 25 Go à vie | 0 $ |
| Application Insights / Log Analytics | 5 Go d'ingestion par mois | 0 $ |
| Alerte | quelques centimes par règle | < 0,50 $ |
| ACR Basic | **non utilisé** — GHCR est gratuit | 0 $ |
| **Total estimé** | | **0 à 0,70 $** |

Décision structurante : l'image est publiée sur **GitHub Container Registry**, gratuit, et non sur
un ACR Basic à ≈0,17 $/jour. Sur 15 jours, cela aurait représenté **≈2,50 $** — soit plus de
soixante fois le coût total réel du projet.

## Coût réel

Relevé par Cost Management, périmètre `rg-projet-cropyield` :

| Service | Coût |
|---|---|
| Azure Container Apps | 0,0197 € |
| Storage | 0,0127 € |
| Azure Monitor | 0,0050 € |
| Azure App Service *(plan Flex Consumption)* | 0,0000 € |
| Azure Cosmos DB | 0,0000 € |
| Functions | 0,0000 € |
| Event Grid | 0,0000 € |
| Log Analytics | 0,0000 € |
| Bandwidth | 0,0000 € |
| **Total** | **0,0374 €** |

![Coût réel par service](captures/couts.jpg)

> **Pourquoi la capture est filtrée sur le groupe de ressources et non sur l'étiquette.** Azure
> **ne propage pas** les étiquettes d'un groupe de ressources aux enregistrements de coût : dans
> Cost Analysis, un filtre « Étiquette » sur `projet` renvoie « Aucun élément trouvé », parce que
> seules les étiquettes posées sur chaque ressource individuelle y apparaissent. Le périmètre
> `rg-projet-cropyield` est strictement équivalent ici — ce groupe ne contient que les ressources
> de ce projet, et il porte bien les étiquettes `projet=dscc` et `equipe=cropyield` exigées par la
> section 4.7. Appliquer les étiquettes à chaque ressource a posteriori ne changerait rien aux
> coûts déjà enregistrés, qui ne sont pas réétiquetés rétroactivement.

Budget : **25 $**, dépense relevée **0,034 €**, soit **0,13 %** de l'enveloppe. Les trois alertes
à 20, 50 et 80 % sont actives et n'ont jamais été déclenchées.

## Écart entre l'estimation et le réel

L'écart est **favorable** : 0,04 € contre une estimation de 0 à 0,70 $. Trois raisons.

**Les offres gratuites ont absorbé la quasi-totalité de la charge.** Cosmos DB en Free Tier,
Functions sous le quota Flex Consumption, Event Grid très loin des 100 000 opérations, et
Log Analytics très loin des 5 Go — l'espace n'a ingéré que 8,6 Mo le jour le plus chargé, pour un
plafond fixé à 0,2 Go/jour.

**Container Apps à zéro réplica est réellement gratuit au repos.** Les 0,0197 € correspondent aux
quelques minutes d'exécution réelle pendant les mises au point et les démonstrations. Le reste du
temps, l'application était à 0 réplica et ne facturait rien. C'est visible dans les démonstrations :
la première requête après une période creuse attend une dizaine de secondes.

**L'alerte a coûté moins que prévu.** Une règle de journal évaluée toutes les 15 minutes, estimée à
moins de 0,50 $, ressort à quelques millièmes d'euro sur la période — elle est comptée dans les
0,0050 € d'Azure Monitor.

Le poste le plus cher du projet, Container Apps, représente **2 centimes**. À ce niveau, le coût
n'est pas un sujet : la vraie discipline a porté sur les quotas et les régions autorisées, pas sur
la facture.

## Nettoyage

À exécuter **après la soutenance**, puis à documenter ici par une capture :

```bash
az group delete -n rg-projet-cropyield --yes --no-wait
az group exists -n rg-projet-cropyield          # doit renvoyer false
az group list -o table                          # aucun DefaultResourceGroup-* restant
```

> **Attention** : l'abonnement porte déjà un `DefaultResourceGroup-PAR` issu d'un TP antérieur,
> repéré dès la création du socle. L'énoncé exige que la preuve finale ne montre aucun
> `DefaultResourceGroup-*`. Il faudra donc le supprimer aussi, ou expliquer son origine à la
> soutenance. C'est précisément pour éviter d'en créer un nouveau que l'espace Log Analytics a été
> créé explicitement dans le groupe du projet.

<!-- À compléter après la soutenance : captures de az group exists et az group list -->
