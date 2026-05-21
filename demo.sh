#!/bin/bash
# =============================================================================
# DEMO Azure Storage — Clase 4 UNIR (Módulo 3. Azure)
# Duración objetivo: 15 minutos
# =============================================================================
# PRE-REQUISITOS:
#   - az login                  (sesión activa)
#   - terraform >= 1.5
#   - jq                        (parsing JSON)
#   - clave SSH en ~/.ssh/id_ed25519.pub
#
# FLUJO:
#   PASO 0  Despliegue Terraform (si no existe)
#   PASO 1  Listar todos los recursos desplegados
#   PASO 2  BLOB — upload, list, download, change tier (Hot→Cool)
#   PASO 3  BLOB — generar SAS URL (acceso temporal sin credenciales)
#   PASO 4  FILES — listar el share y verificar el fichero creado por la VM
#   PASO 5  QUEUE — enviar y leer un mensaje
#   PASO 6  TABLE — insertar y consultar una entidad NoSQL
#   PASO 7  Mostrar Lifecycle Management Policy
#   PASO 8  Conectar a la VM y verificar el mount SMB
#   PASO 9  Limpieza (terraform destroy)
# =============================================================================

set -euo pipefail

# ─── Colores ────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

step() { echo -e "\n${CYAN}━━━ $1 ━━━${NC}\n"; }
ok()   { echo -e "${GREEN}✓ $1${NC}"; }
info() { echo -e "${YELLOW}ℹ $1${NC}"; }
err()  { echo -e "${RED}✗ $1${NC}"; }
pause() { read -rp $'\n[Enter para continuar...]' _; }

# ─── PASO 0: Despliegue Terraform ────────────────────────────────────────────
step "PASO 0 · Desplegar infraestructura con Terraform"

if [ ! -f .terraform.lock.hcl ]; then
  info "Inicializando Terraform..."
  terraform init
fi

terraform apply -auto-approve

# Capturar outputs
RG=$(terraform output -raw resource_group_name)
STORAGE_ACCOUNT=$(terraform output -raw storage_account_name)
CONTAINER=$(terraform output -raw blob_container_name)
SHARE=$(terraform output -raw files_share_name)
QUEUE=$(terraform output -raw queue_name)
TABLE=$(terraform output -raw table_name)
ACCOUNT_KEY=$(terraform output -raw storage_account_key)
VM_IP=$(terraform output -raw vm_public_ip)
PORTAL=$(terraform output -raw portal_url)

ok "Infraestructura desplegada"
echo
echo "   Resource Group  : $RG"
echo "   Storage Account : $STORAGE_ACCOUNT"
echo "   VM Public IP    : $VM_IP"
echo "   Portal          : $PORTAL"

pause

# ─── PASO 1: Recursos desplegados ────────────────────────────────────────────
step "PASO 1 · Recursos en el Resource Group"

az resource list --resource-group "$RG" \
  --query "[].{Name:name, Type:type, Location:location}" \
  --output table

pause

# ─── PASO 2: BLOB — upload, list, download, change tier ──────────────────────
step "PASO 2 · Blob Storage — upload, list, download, change tier"

echo "Hola desde Azure Blob Storage. Generado el $(date)" > /tmp/demo-blob.txt
info "Subiendo /tmp/demo-blob.txt al container '$CONTAINER'..."
az storage blob upload \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --container-name "$CONTAINER" --name "demo-blob.txt" \
  --file /tmp/demo-blob.txt --overwrite --output none
ok "Blob subido"

info "Listando blobs del container..."
az storage blob list \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --container-name "$CONTAINER" \
  --query "[].{Name:name, Tier:properties.blobTier, Size:properties.contentLength}" \
  --output table

info "Cambiando tier del blob: Hot → Cool (más barato para datos poco accedidos)..."
az storage blob set-tier \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --container-name "$CONTAINER" --name "demo-blob.txt" \
  --tier Cool --output none

az storage blob show \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --container-name "$CONTAINER" --name "demo-blob.txt" \
  --query "{Name:name, Tier:properties.blobTier, AccessTierChangeTime:properties.blobTierChangeTime}" \
  --output table
ok "Tier cambiado a Cool — ahorro de coste de almacenamiento, mayor coste por operación"

pause

# ─── PASO 3: BLOB — SAS URL ──────────────────────────────────────────────────
step "PASO 3 · Blob Storage — SAS URL (acceso temporal sin credenciales)"

# Compatibilidad macOS y Linux para fecha +1h
EXPIRY=$(date -u -v+1H '+%Y-%m-%dT%H:%MZ' 2>/dev/null || date -u -d '+1 hour' '+%Y-%m-%dT%H:%MZ')

SAS_URL=$(az storage blob generate-sas \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --container-name "$CONTAINER" --name "demo-blob.txt" \
  --permissions r --expiry "$EXPIRY" --full-uri --output tsv)

echo "URL temporal (válida 1 hora, solo lectura):"
echo "$SAS_URL"
echo
info "Probando descarga con curl SIN credenciales..."
curl -s "$SAS_URL" | head -c 200
echo
ok "Caso de uso real: compartir un fichero con un cliente externo durante X tiempo"

pause

# ─── PASO 4: FILES — listar share ────────────────────────────────────────────
step "PASO 4 · Azure Files — el share '$SHARE'"

info "Ficheros creados por la VM al arrancar (cloud-init)..."
az storage file list \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --share-name "$SHARE" --output table

info "Subiendo un fichero adicional desde la consola..."
echo "Subido desde la máquina del profesor el $(date)" > /tmp/desde-profesor.txt
az storage file upload \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --share-name "$SHARE" --source /tmp/desde-profesor.txt --output none
ok "Fichero subido al share — visible inmediatamente desde la VM en /mnt/azfiles"

pause

# ─── PASO 5: QUEUE — enviar y leer mensajes ──────────────────────────────────
step "PASO 5 · Azure Queue — mensajería asíncrona"

info "Encolando 3 mensajes..."
for i in 1 2 3; do
  az storage message put \
    --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
    --queue-name "$QUEUE" \
    --content "Pedido #$i del $(date '+%H:%M:%S')" --output none
done
ok "3 mensajes encolados"

info "Tamaño de la cola..."
az storage queue stats \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --name "$QUEUE" --output table

info "Peek (lectura sin desencolar) del primer mensaje..."
az storage message peek \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --queue-name "$QUEUE" \
  --query "[].{MessageText:content, InsertionTime:insertionTime}" --output table

pause

# ─── PASO 6: TABLE — NoSQL clave-valor ───────────────────────────────────────
step "PASO 6 · Azure Table — NoSQL clave-valor"

info "Insertando 2 entidades..."
az storage entity insert \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --table-name "$TABLE" \
  --entity PartitionKey=ES RowKey=001 Nombre=Roberto Ciudad=Madrid \
  --output none

az storage entity insert \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --table-name "$TABLE" \
  --entity PartitionKey=ES RowKey=002 Nombre=Lucía Ciudad=Barcelona \
  --output none
ok "2 entidades insertadas"

info "Consultando entidades de la partición 'ES'..."
az storage entity query \
  --account-name "$STORAGE_ACCOUNT" --account-key "$ACCOUNT_KEY" \
  --table-name "$TABLE" \
  --filter "PartitionKey eq 'ES'" \
  --query "items[].{PK:PartitionKey, RK:RowKey, Nombre:Nombre, Ciudad:Ciudad}" \
  --output table

pause

# ─── PASO 7: Lifecycle Policy ────────────────────────────────────────────────
step "PASO 7 · Lifecycle Management Policy (automatización de tiers)"

info "Política configurada en Terraform: Hot → Cool (30d) → Archive (90d) → Delete (365d)"
az storage account management-policy show \
  --account-name "$STORAGE_ACCOUNT" --resource-group "$RG" \
  --query "policy.rules[].{Rule:name, Enabled:enabled, Filter:definition.filters.prefixMatch}" \
  --output table 2>/dev/null || info "(La política se aplicará automáticamente al cumplirse los días configurados)"

echo
info "Ver en el portal:"
echo "$PORTAL"
echo "  → Data management → Lifecycle management"

pause

# ─── PASO 8: Verificar mount SMB en la VM ────────────────────────────────────
step "PASO 8 · Conectar a la VM y verificar el mount Azure Files"

cat <<EOF
Comando para conectar (puede tardar 1-2 min en arrancar la VM tras el apply):

  ssh azureuser@$VM_IP

Una vez dentro, ejecutar:

  ls -la /mnt/azfiles/
  cat /mnt/azfiles/desde-la-vm.txt
  cat /mnt/azfiles/desde-profesor.txt    # subido desde la consola en PASO 4
  df -h | grep azfiles
  echo "Hola desde la VM \$(date)" >> /mnt/azfiles/logs/eventos.log

Esto demuestra: el share es bidireccional. CLI ↔ VM ↔ Portal ↔ Otra VM → todos
ven el mismo contenido.

EOF

# ─── PASO 9: Limpieza ────────────────────────────────────────────────────────
step "PASO 9 · Limpieza (al final de la clase)"

cat <<EOF
Para destruir TODA la infra y dejar de pagar:

  terraform destroy -auto-approve

Coste estimado de esta demo (Sweden Central, Standard LRS, B2pts_v2 ARM, 1h):

  Con FREE TIER activo (cuenta nueva, 12 meses):
    - Storage Account, Blob, Files       : 0,00 € (dentro del free tier)
    - VM Standard_B2pts_v2 (1 h)         : 0,00 € (dentro de 750 h/mes)
    - Public IP Standard, 1 h            : ~0,005 €
    - Disco gestionado 30 GB Standard, 1h: ~0,002 €
    ──────────────────────────────────────────
    TOTAL con free tier                  : < 0,01 € por hora

  Sin free tier (subscription paid):
    - VM Standard_B2pts_v2, 1h           : ~0,005-0,008 € (ARM Ampere Altra)
    - Storage + Blob + Files             : ~0,001 €
    - Public IP + Disk                   : ~0,007 €
    ──────────────────────────────────────────
    TOTAL aproximado                     : < 0,02 € por hora

EOF

ok "Demo completa"
