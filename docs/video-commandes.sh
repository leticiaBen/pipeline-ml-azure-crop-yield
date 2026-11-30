#!/usr/bin/env bash
# =============================================================================
#  Commandes du tournage — livrable L5
#
#  Ne pas executer ce fichier d'un bloc : il est fait pour etre ouvert a cote
#  de la camera et colle commande par commande, dans l'ordre du script
#  (docs/video-script.md).
#
#  Avant de lancer la camera :
#    source docs/video-commandes.sh    # charge les variables, n'execute rien
# =============================================================================

export API="https://api-cropyield.calmmoss-a33fdd9d.francecentral.azurecontainerapps.io"
export FUNC="https://func-cropyield.azurewebsites.net"
export SITE="https://stcropyieldpipe.z28.web.core.windows.net"
export ST=stcropyieldpipe
export RG=rg-projet-cropyield

# --- Plan 1:25 — l'API en production -----------------------------------------
# Le premier appel attend une dizaine de secondes : c'est voulu, ne pas couper.
# curl -s $API/health | jq
# curl -s $API/version | jq          # le champ commit = celui qu'on vient d'approuver
# curl -s -X POST $API/predict -H 'Content-Type: application/json' \
#   -d '{"Area":"France","Item":"Potatoes","Year":2012,
#        "average_rain_fall_mm_per_year":867,"pesticides_tonnes":72000,"avg_temp":11.2}' | jq

# --- Plan 1:55 — le rejet par l'API ------------------------------------------
# curl -s -o /dev/null -w 'HTTP %{http_code}\n' -X POST $API/predict \
#   -H 'Content-Type: application/json' \
#   -d '{"Area":"France","Item":"Potatoes","Year":2012,
#        "average_rain_fall_mm_per_year":-500,"pesticides_tonnes":72000,"avg_temp":11.2}'

# --- Plan 2:10 — dépôt d'un fichier valide -----------------------------------
# Utiliser un nom jamais déposé, sinon l'idempotence écrase le résultat
# précédent sans qu'on voie rien changer.
# az storage blob upload --account-name $ST -c input -n demo_valide.csv \
#   -f samples/valid/batch_005.csv --overwrite
# az storage blob list --account-name $ST -c output --query "[].name" -o tsv

# --- Plan 2:40 — fichier invalide --------------------------------------------
# az storage blob upload --account-name $ST -c input -n demo_invalide.csv \
#   -f samples/invalid/colonne_manquante.csv --overwrite
# az storage blob list --account-name $ST -c rejected --query "[].name" -o tsv
# az storage blob metadata show --account-name $ST -c rejected -n demo_invalide.csv

# --- Plan 3:00 — fichier empoisonné ------------------------------------------
# Compter environ 2 min 30 : cinq tentatives espacées de 30 secondes.
# az storage blob upload --account-name $ST -c input -n demo_poison.csv \
#   -f samples/poison/pluie_negative.csv --overwrite
# az storage message peek --queue-name inference-requests-poison \
#   --account-name $ST --num-messages 10

# --- Plan 3:25 — tableau de bord ---------------------------------------------
# open $SITE

# --- Plan 4:20 — réplicas revenus à zéro -------------------------------------
# À filmer après plusieurs minutes sans trafic.
# az containerapp revision list -n api-cropyield -g $RG \
#   --query "[?properties.active].{revision:name, replicas:properties.replicas}" -o table

# --- Après la soutenance — nettoyage -----------------------------------------
# az group delete -n $RG --yes --no-wait
# az group exists -n $RG            # doit renvoyer false
# az group list -o table            # aucun DefaultResourceGroup-* restant
