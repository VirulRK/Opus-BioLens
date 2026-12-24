#!/usr/bin/env bash
# BioLens — One-shot Azure Cloud Shell setup script (Zero local install needed!)
# Run inside Azure Portal Cloud Shell (Bash): https://shell.azure.com
set -euo pipefail

# 1. Configuration — use japaneast (Tokyo) because Groq/OpenAI/Gemini geo-block
#    eastasia (Hong Kong) with HTTP 403 Forbidden.
RG="biolens-rg"
LOCATION="japaneast"
ENV_NAME="biolens-env-jp"
STORAGE_NAME="biolensstor$RANDOM"
PLACEHOLDER_IMAGE="mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"

echo "=== 1. Checking active Azure subscription ==="
SUB_ID=$(az account show --query id -o tsv)
echo "Subscription: $(az account show --query name -o tsv) ($SUB_ID)"

echo "=== 2. Registering required Azure providers (safe if already registered) ==="
az provider register --namespace Microsoft.App --wait
az provider register --namespace Microsoft.OperationalInsights --wait
az provider register --namespace Microsoft.Storage --wait
az provider register --namespace Microsoft.CognitiveServices --wait

echo "=== 3. Creating Resource Group: $RG ($LOCATION) ==="
az group create --name "$RG" --location "$LOCATION" -o table

echo "=== 4. Creating Storage Account & 3 Private Blob Containers ==="
az storage account create \
  --name "$STORAGE_NAME" \
  --resource-group "$RG" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --allow-blob-public-access false \
  -o table

BLOB_CONN=$(az storage account show-connection-string \
  --name "$STORAGE_NAME" \
  --resource-group "$RG" \
  --query connectionString -o tsv)

for C in original-reports-dev original-reports-staging original-reports; do
  az storage container create \
    --name "$C" \
    --connection-string "$BLOB_CONN" \
    --public-access off \
    -o none
  echo "  Created private Blob container: $C"
done

echo "=== 5. Creating Azure Container Apps Environment: $ENV_NAME ==="
az containerapp env create \
  --name "$ENV_NAME" \
  --resource-group "$RG" \
  --location "$LOCATION" \
  --logs-destination none \
  -o table

echo "=== 6. Creating 3 Scale-to-Zero Container Apps (dev, staging, prod) ==="
create_app() {
  local APP="$1"
  local DEV_FLAG="$2"
  local DB_NAME="$3"
  local CONTAINER_NAME="$4"
  echo "  Creating $APP (DB=$DB_NAME, Blob=$CONTAINER_NAME, minReplicas=0)..."
  az containerapp create \
    --name "$APP" \
    --resource-group "$RG" \
    --environment "$ENV_NAME" \
    --image "$PLACEHOLDER_IMAGE" \
    --target-port 8000 \
    --ingress external \
    --cpu 1.0 \
    --memory 2.0Gi \
    --min-replicas 0 \
    --max-replicas 2 \
    --env-vars \
      "DEV_MODE=$DEV_FLAG" \
      "MONGO_DB_NAME=$DB_NAME" \
      "AZURE_BLOB_CONTAINER=$CONTAINER_NAME" \
      "AI_PROVIDER=groq" \
      "OCR_MAX_CONCURRENCY=2" \
      "AZURE_DOC_INTEL_MODEL=prebuilt-layout" \
      "AZURE_DOC_INTEL_API_VERSION=2024-11-30" \
    -o none
}

create_app "biolens-ocr-dev"     "true"  "biolens_dev"     "original-reports-dev"
create_app "biolens-ocr-staging" "true"  "biolens_staging" "original-reports-staging"
create_app "biolens-ocr-prod"    "false" "biolens"         "original-reports"

echo ""
echo "=== 7. Your 3 Live Azure Container App URLs ==="
for APP in biolens-ocr-dev biolens-ocr-staging biolens-ocr-prod; do
  FQDN=$(az containerapp show --name "$APP" --resource-group "$RG" --query properties.configuration.ingress.fqdn -o tsv)
  echo "  $APP  -->  https://$FQDN"
done

echo ""
echo "=== 8. Creating GitHub Actions Service Principal (scoped ONLY to $RG) ==="
echo "COPY THE JSON BELOW AND SAVE IT AS GITHUB SECRET: AZURE_CREDENTIALS"
az ad sp create-for-rbac \
  --name "biolens-github-actions" \
  --role contributor \
  --scopes "/subscriptions/$SUB_ID/resourceGroups/$RG" \
  --sdk-auth

echo ""
echo "=== DONE! ==="
echo "Storage Account: $STORAGE_NAME"
echo "Next: Add MONGO_URI, AI_API_KEY, AZURE_DOC_INTEL_ENDPOINT, AZURE_DOC_INTEL_KEY, JWT_SECRET, and AZURE_STORAGE_CONNECTION_STRING as Container App secrets."
