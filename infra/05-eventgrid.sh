#!/usr/bin/env bash
# =============================================================================
#  Abonnement Event Grid : Blob Storage -> fonction dispatcher
#
#  A EXECUTER EN DERNIER. Azure valide le point de terminaison au moment de
#  creer l'abonnement : tant que la fonction dispatcher n'est pas deployee,
#  la creation echoue. Lancer 04-functions.sh avant celui-ci.
# =============================================================================
set -euo pipefail

EQ=cropyield
RG=rg-projet-$EQ
ST=st${EQ}pipe
FUNC=func-$EQ

ST_ID=$(az storage account show -n "$ST" -g "$RG" --query id -o tsv)
FUNC_ID=$(az functionapp show -n "$FUNC" -g "$RG" --query id -o tsv)

# Le filtre est double, et c'est voulu :
#   --included-event-types  ne reagir qu'a la creation de blob
#   --subject-begins-with   et seulement dans le conteneur input/
# Sans le second, un fichier ecrit par le worker dans output/ relancerait le
# dispatcher, qui le remettrait en file : boucle infinie, et facture avec.
az eventgrid event-subscription create -n blob-to-dispatcher \
  --source-resource-id "$ST_ID" \
  --endpoint-type azurefunction \
  --endpoint "${FUNC_ID}/functions/dispatcher" \
  --included-event-types Microsoft.Storage.BlobCreated \
  --subject-begins-with /blobServices/default/containers/input/

# Verification
az eventgrid event-subscription show -n blob-to-dispatcher \
  --source-resource-id "$ST_ID" \
  --query "{nom:name, etat:provisioningState, types:filter.includedEventTypes, \
            prefixe:filter.subjectBeginsWith, destination:destination.endpointType}" -o json
