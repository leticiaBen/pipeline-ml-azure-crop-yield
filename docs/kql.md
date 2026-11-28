# Requêtes KQL — livrable L2, section 4.5

À exécuter dans **Application Insights → Logs** (ressource `appi-cropyield`), ou en ligne de
commande :

```bash
az monitor app-insights query --app appi-cropyield -g rg-projet-cropyield \
  --offset 24h --analytics-query "<la requête>"
```

> **Piège** : `az monitor app-insights query` applique un `--offset` de **1 heure par défaut**,
> qui s'intersecte avec le filtre temporel de la requête. Un `ago(5d)` dans la requête ne sert à
> rien sans `--offset 5d` : la commande renvoie zéro ligne et laisse croire qu'aucune donnée
> n'est collectée. Dans le portail, le sélecteur de plage joue le même rôle.

---

## 1. Inférences par heure

Volume servi par l'API, heure par heure. C'est la vue qui montre que le pipeline tourne.

```kusto
customMetrics
| where name == "inferences_total"
| summarize inferences = sum(valueSum) by heure = bin(timestamp, 1h)
| order by heure asc
| render timechart
```

`inferences_total` est l'une des deux métriques personnalisées exigées par la section 4.5. Elle
est émise par l'API à chaque prédiction servie, avec la culture et la version du modèle en
dimensions.

---

## 2. Les 5 fichiers les plus lents

Quel lot a coûté le plus de temps au worker, et combien de lignes il contenait.

```kusto
traces
| where cloud_RoleName == "func-cropyield"
| where message startswith "worker: " and message has "traite"
| parse message with "worker: " fichier:string " traite, " lignes:int " lignes en " duree:real " ms"
| summarize duree_ms = max(duree), lignes = max(lignes) by fichier
| top 5 by duree_ms desc
```

Variante plus robuste, qui s'appuie sur les métriques du runtime Functions plutôt que sur le
texte des traces :

```kusto
customMetrics
| where name == "worker AvgDurationMs"
| summarize duree_ms = max(value) by bin(timestamp, 5m)
| top 5 by duree_ms desc
```

---

## 3. Répartition des codes HTTP et des erreurs

Le rapport entre succès et rejets. Les **422** y sont visibles : ce sont les fichiers empoisonnés
refusés par la validation Pydantic, et c'est eux qui alimentent la file `-poison`.

```kusto
requests
| summarize appels = count() by code = tostring(resultCode), operation = name
| order by appels desc
```

Et le détail des exceptions, celles-là mêmes qui déclenchent l'alerte :

```kusto
exceptions
| summarize occurrences = count() by type = tostring(type), fonction = tostring(cloud_RoleName)
| order by occurrences desc
```

---

## Alerte

| | |
|---|---|
| Nom | `alerte-erreurs-pipeline` |
| Type | alerte de journal, évaluée toutes les **15 min** |
| Requête | `exceptions` |
| Condition | `Count > 3` sur une fenêtre de 15 min |
| Sévérité | 2 (avertissement) |
| Action | groupe `ag-cropyield`, notification par e-mail |

Le seuil de 3 n'est pas arbitraire : **un seul fichier empoisonné produit 5 exceptions**, puisque
le worker réessaie 5 fois avant d'envoyer le message en file `-poison`. L'alerte se déclenche donc
dès qu'un fichier empoisonné traverse le pipeline, et c'est ainsi qu'elle a été déclenchée
volontairement — sans artifice, par le chemin d'échec prévu du projet.
