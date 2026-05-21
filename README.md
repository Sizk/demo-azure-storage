# Demo Azure Storage — Clase 4 UNIR

Demo de **Azure Storage** con Terraform para la asignatura *Módulo 3. Microsoft Azure* de UNIR.
Acompaña al `script-clase.md` (1 hora: 45 min teoría + 15 min demo).

**Región**: `swedencentral` · **VM**: `Standard_B2pts_v2` (ARM Ampere Altra, free tier eligible)

---

## 🎯 ¿Qué despliega?

Una infraestructura mínima que cubre **los 4 servicios de Azure Storage** + una **VM Linux** que monta el File Share por SMB:

```
┌─ Resource Group: rg-demo-storage ──────────────────────────────────┐
│                                                                     │
│  ┌─ Storage Account: stdemounir2026sc (Standard GPv2 LRS Hot) ───┐ │
│  │   • Blob container "demo-blobs"  (Lifecycle: Hot→Cool→Archive)│ │
│  │   • File share "demo-files"      (SMB, 1 GiB)                 │ │
│  │   • Queue "demo-queue"                                         │ │
│  │   • Table "demoTable"                                          │ │
│  │   • soft-delete 7d, versioning, change feed, TLS1.2+, HTTPS   │ │
│  └────────────────────────────────────────────────────────────────┘ │
│                                  ▲                                  │
│                                  │ SMB mount /mnt/azfiles           │
│  ┌─ VNet 10.0.0.0/16 ────────────┼──────────────────────────────┐  │
│  │  ┌─ Subnet 10.0.1.0/24 ───────┼─────┐                        │  │
│  │  │  ┌─ NSG (SSH 22) ─┐        │     │                        │  │
│  │  │  │ VM Ubuntu 24.04│ ◀──────┘     │                        │  │
│  │  │  │ B2pts_v2 ARM   │ ◀── Public IP                         │  │
│  │  │  └────────────────┘                                       │  │
│  │  └────────────────────────────────────────────────────────────┘  │
│  └────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

| Recurso | Tier / Tipo | Por qué |
|---|---|---|
| Region | **Sweden Central** | 3 AZ disponibles (apta para ZRS/GZRS) · Datacenter sostenible · Latencia razonable desde España |
| Storage Account | Standard GPv2, LRS, Hot | Tier mínimo = mínimo coste · **5 GB Blob + 100 GB Files free 12 meses** |
| Blob container | Privado | Protección de datos por defecto |
| Lifecycle policy | Hot → Cool (30d) → Archive (90d) → Delete (365d) | Demuestra automatización de tiers |
| Blob versioning | Activado | Protección contra sobreescritura |
| Soft-delete | 7 días | Recuperación ante borrado accidental |
| File share | SMB, 1 GiB quota | Mínimo permitido (cubierto por free tier) |
| VM | **Standard_B2pts_v2** (ARM Ampere Altra, 2 vCPU, 1 GiB) | **Free tier 750h/mes 12 meses** · ARM = más eficiente energéticamente |
| Imagen VM | Ubuntu 24.04 LTS **ARM64** Gen2 | URN: `Canonical:ubuntu-24_04-lts:server-arm64:latest` |
| OS Disk | Standard_LRS HDD, 30 GB | Más barato fuera de free tier (~0,002 €/h) |

---

## 📋 Prerrequisitos

```bash
# 1. CLI de Azure
brew install azure-cli                 # macOS
# o: winget install Microsoft.AzureCLI  (Windows)
# o: apt install azure-cli              (Linux)

# 2. Terraform >= 1.5
brew install terraform

# 3. jq (parsing JSON en demo.sh)
brew install jq

# 4. Clave SSH (si no existe)
ls ~/.ssh/id_ed25519.pub || ssh-keygen -t ed25519 -C "demo-azure"

# 5. Login en Azure
az login
az account set --subscription "6bd8cdfb-6851-450d-977b-dfb5f1124a5a"
az account show -o table
```

> Si tu suscripción tiene otro ID, edita `variables.tf` (`subscription_id`) **o** sobrescríbelo con `-var subscription_id="..."` en el `apply`.

---

## 🚀 Despliegue rápido (3 minutos antes de la clase)

```bash
cd "Módulo 3. Microsoft Azure_/demo-storage"

terraform init
terraform apply -auto-approve

terraform output                       # ver IPs, nombres, URL del portal
```

⏱ Tiempo aproximado: **3 minutos** (mayoría son la VM y la propagación de la Storage Account).

---

## 🎬 Ejecutar la demo guiada

```bash
./demo.sh
```

El script va paso a paso (haz Enter para avanzar). Cubre:

| Paso | Servicio | Qué muestra |
|---|---|---|
| 0 | Terraform | Despliegue (si no estaba) |
| 1 | Visión general | Lista de recursos en el RG |
| 2 | Blob | upload + list + change tier (Hot → Cool) |
| 3 | Blob | SAS URL + descarga sin credenciales |
| 4 | Files | listar share + subir desde CLI |
| 5 | Queue | enqueue 3 mensajes + peek |
| 6 | Table | insertar 2 entidades + query NoSQL |
| 7 | Lifecycle | ver política aplicada |
| 8 | VM | guion para SSH y comprobar mount SMB |
| 9 | Cleanup | guía para `terraform destroy` |

> **Tip para clase**: deja la infra desplegada **antes de empezar** (justo al entrar a la sala). Así los 15 min los dedicas a la parte interactiva, no a esperar al `apply`.

---

## 🧰 Comandos útiles fuera del script

```bash
# Capturar la clave en una variable de entorno (útil para encadenar comandos)
export ACCOUNT_KEY=$(terraform output -raw storage_account_key)
export SA=$(terraform output -raw storage_account_name)

# Listar todos los blobs y su tier
az storage blob list -c demo-blobs --account-name $SA --account-key $ACCOUNT_KEY \
  --query "[].{Name:name, Tier:properties.blobTier}" -o table

# Ver propiedades del Storage Account (replicación, kind, access tier)
az storage account show -n $SA \
  --query "{Name:name, Kind:kind, SKU:sku.name, AccessTier:accessTier}" -o table

# Generar SAS URL para todo el container (no un blob individual)
az storage container generate-sas -n demo-blobs --account-name $SA --account-key $ACCOUNT_KEY \
  --permissions rl --expiry $(date -u -v+1H '+%Y-%m-%dT%H:%MZ') -o tsv

# Ver consumo del File Share
az storage share stats --account-name $SA --account-key $ACCOUNT_KEY -n demo-files -o tsv

# Ver la lifecycle policy actual
az storage account management-policy show \
  --account-name $SA -g rg-demo-storage -o yaml
```

---

## 🐛 Troubleshooting

### `Error: A resource with the ID … already exists`
Otra cuenta/persona usó el mismo `storage_account_name`. Cambia el valor en `variables.tf` (debe ser único globalmente).

### `Error: Insufficient quota`
Tu suscripción no tiene cuota para `Standard_B2pts_v2` (ARM) en la región. Soluciones:
- Cambia `vm_size` a `Standard_B2ats_v2` (AMD x86_64, también free tier).
- Si eso tampoco funciona, prueba `Standard_B1s` o `Standard_B2s` (legacy, no free tier nuevo).
- Cambia `location` a otra región que soporte ARM (`westeurope`, `northeurope`, `uksouth`...).
- Pide aumento de cuota: `az vm list-usage -l swedencentral -o table`.

### `cifs-utils: package not found` en cloud-init
Ocurre si Ubuntu no tiene conectividad a los repos al arrancar. Conéctate por SSH y reintenta:
```bash
sudo apt update && sudo apt install -y cifs-utils
sudo mount -a
```

### El share SMB no monta automáticamente
1. Verifica el log de cloud-init en la VM:
   ```bash
   sudo cat /var/log/cloud-init-output.log | grep -i mount
   ```
2. Comprueba conectividad al endpoint:
   ```bash
   nc -zv ${SA}.file.core.windows.net 445
   ```
   *Si falla:* tu ISP/red bloquea el puerto 445. Usa el endpoint privado de Azure Files o conecta desde otra red.

### `terraform destroy` se queda colgado
A veces Azure tarda en liberar la SA. Espera 2-3 min y vuelve a ejecutar:
```bash
terraform destroy -auto-approve
```
Si sigue, borra el RG manualmente:
```bash
az group delete --name rg-demo-storage --yes --no-wait
```
Y limpia el state local:
```bash
rm -f terraform.tfstate*
```

### El blob soft-deletado ya no aparece
Es lo esperado: aparece **solo** si activas el filtro "Show deleted blobs" en el portal, o vía CLI:
```bash
az storage blob list -c demo-blobs --account-name $SA --account-key $ACCOUNT_KEY \
  --include d -o table
```

---

## 💰 Coste estimado

### Cuenta NUEVA (primeros 12 meses) — **dentro del free tier**

| Recurso | Free tier 12 meses | Cubre nuestra demo |
|---|---|---|
| VM Standard_B2pts_v2 (Linux ARM) | 750 h/mes | ✅ Sí (1 h <<< 750 h) |
| Managed Disks (2 × 64 GB Premium SSD P6) | Sí | ⚠️ Usamos Standard_LRS HDD 30 GB (no aplica el free tier P6, pero coste mínimo) |
| Blob Storage LRS Hot | 5 GB | ✅ Sí (~1 KB) |
| Azure Files LRS | 100 GB | ✅ Sí (~1 KB) |
| Bandwidth outbound | 15 GB/mes | ✅ Sí |
| Public IP Standard | ❌ No incluida en free tier | ~0,005 €/h (~3,50 €/mes 24x7) |

**Coste total con free tier activo: ~0,005 €/hora** (solo IP pública)

### Cuenta SIN free tier (paid subscription)

| Recurso | Coste/hora | Coste/mes (24×7) |
|---|---|---|
| Storage Account (LRS, vacía) | ~0,00 € | ~0,02 € |
| Blob 1 GiB Hot | ~0,00003 € | ~0,02 € |
| File Share Pay-as-you-go (uso real ~MB) | ~0,00 € | ~0,06 € |
| VM **Standard_B2pts_v2** (ARM burstable) | ~0,005-0,008 € | ~3,70-5,80 € |
| Public IP Standard | ~0,005 € | ~3,50 € |
| OS Disk 30 GB Standard_LRS HDD | ~0,002 € | ~1,30 € |
| **TOTAL aproximado** | **< 0,02 €/h** | **~9-11 €/mes** |

> Precios estimados región `swedencentral`, mayo 2026 — verificados en [vantage.sh/azure/vm/b2pts-v2](https://instances.vantage.sh/azure/vm/b2pts-v2). **Siempre `terraform destroy` al acabar.**

### 🌱 Bonus: ARM y Sweden Central

- **ARM (Ampere Altra)** suele ser **20-40% más eficiente energéticamente** que x86_64 equivalente. Microsoft Cobalt 100 (también ARM) y AWS Graviton siguen la misma tendencia: ARM en cloud es la dirección de viaje para reducir coste y huella de carbono.
- **Sweden Central** está alimentada mayoritariamente con **energía renovable** (hidroeléctrica + eólica). Un detalle pedagógico para sostenibilidad en cloud.

### Free tier — referencia oficial

- Lista completa de servicios free: https://azure.microsoft.com/en-us/pricing/free-services/
- Detalles del free tier 12 meses: solo cuentas **nuevas** (primer registro), automático al activar la suscripción
- El "always free" (Cosmos DB 1000 RU/s, Functions 1M req/mes, etc.) se mantiene siempre

---

## 📚 Referencias oficiales

- Azure Storage overview: https://learn.microsoft.com/en-us/azure/storage/common/storage-introduction
- Replicación: https://learn.microsoft.com/en-us/azure/storage/common/storage-redundancy
- Blob tiers: https://learn.microsoft.com/en-us/azure/storage/blobs/access-tiers-overview
- Lifecycle Management: https://learn.microsoft.com/en-us/azure/storage/blobs/lifecycle-management-overview
- Azure Files Provisioned v2 (GA 2025): https://learn.microsoft.com/en-us/azure/storage/files/understanding-billing
- Azure NetApp Files Service Levels: https://learn.microsoft.com/en-us/azure/azure-netapp-files/azure-netapp-files-service-levels

---

## 📁 Estructura del repositorio

```
demo-storage/
├── README.md                    ← este fichero
├── script-clase.md              ← guion de 1h (45 min teoría + 15 min demo)
├── main.tf                      ← Storage Account + Blob/Files/Queue/Table + VM + ARM deployment opcional
├── variables.tf                 ← variables parametrizables
├── outputs.tf                   ← endpoints, IPs, URL del portal, outputs del ARM
├── cloud-init.tpl               ← bootstrap de la VM (instala cifs-utils, monta SMB)
├── demo.sh                      ← script ejecutable (9 pasos guiados)
├── arm-template.json            ← ARM template (Azure Resource Manager) ejemplo - 2ª SA con ZRS
├── arm-template.parameters.json ← parámetros de ejemplo del ARM template
└── terraform.tfstate            ← state de Terraform (NO subir a git con secretos)
```

---

## 📘 Comparativa ARM template vs Terraform

Esta demo incluye un ejemplo de **Azure Resource Manager (ARM) template** — el formato JSON nativo de Microsoft para Infrastructure as Code en Azure. El objetivo es que los alumnos vean **el mismo recurso (una Storage Account) escrito en los dos lenguajes** y puedan elegir con criterio.

### Mismo recurso, dos sintaxis

**Terraform (HCL)** — declarativo, multi-cloud:

```hcl
resource "azurerm_storage_account" "demo" {
  name                     = "stdemounir2026sc"
  resource_group_name      = azurerm_resource_group.demo.name
  location                 = "swedencentral"
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  access_tier              = "Hot"
  min_tls_version          = "TLS1_2"
}
```

**ARM template (JSON)** — declarativo, nativo de Azure:

```json
{
  "type": "Microsoft.Storage/storageAccounts",
  "apiVersion": "2023-05-01",
  "name": "stdemounirarm2026",
  "location": "swedencentral",
  "sku": { "name": "Standard_ZRS" },
  "kind": "StorageV2",
  "properties": {
    "accessTier": "Hot",
    "minimumTlsVersion": "TLS1_2",
    "supportsHttpsTrafficOnly": true,
    "allowBlobPublicAccess": false
  }
}
```

### Diferencias prácticas

| Aspecto | ARM template (JSON) | Terraform (HCL) |
|---|---|---|
| **Mantenedor** | Microsoft | HashiCorp |
| **Cloud** | Solo Azure | Multi-cloud (AWS, GCP, Azure, K8s, etc.) |
| **Sintaxis** | JSON estricto | HCL (más legible, comentarios fáciles) |
| **State management** | No (idempotente, lee del cloud) | Sí (`terraform.tfstate`) |
| **Plan/preview** | `what-if` (CLI) | `terraform plan` |
| **Funciones** | `[parameters('x')]`, `[reference()]`, `[concat()]` | `var.x`, `${}`, `for`, `count`, `for_each` |
| **Bucles e iteración** | `copy` (limitado) | `count`, `for_each` (potente) |
| **Drift detection** | No nativo | Sí (`terraform plan` lo detecta) |
| **Bicep** | Lenguaje moderno que compila a ARM | — |
| **Curva aprendizaje** | Más vertical (JSON verbose) | Más amigable |

### 🚀 Tres formas de desplegar el ARM template

**1. Standalone con Azure CLI** (sin Terraform):

```bash
# 1. Crear el Resource Group si no existe
az group create --name rg-demo-storage --location swedencentral

# 2. (Opcional) Validar el template antes de desplegar
az deployment group validate \
  --resource-group rg-demo-storage \
  --template-file arm-template.json \
  --parameters @arm-template.parameters.json

# 3. Preview con what-if (muestra qué va a cambiar SIN aplicarlo)
az deployment group what-if \
  --resource-group rg-demo-storage \
  --template-file arm-template.json \
  --parameters @arm-template.parameters.json

# 4. Desplegar
az deployment group create \
  --resource-group rg-demo-storage \
  --template-file arm-template.json \
  --parameters @arm-template.parameters.json

# 5. Borrar el deployment (NO borra los recursos creados, solo el historial)
az deployment group delete \
  --resource-group rg-demo-storage \
  --name arm-template
```

**2. Standalone con PowerShell**:

```powershell
New-AzResourceGroupDeployment `
  -ResourceGroupName "rg-demo-storage" `
  -TemplateFile "arm-template.json" `
  -TemplateParameterFile "arm-template.parameters.json"
```

**3. Integrado con Terraform** (recomendado en pipelines mixtos):

```bash
# Activar el flag deploy_arm_example en variables.tf, o pasarlo en CLI:
terraform apply -var deploy_arm_example=true

# Outputs del ARM deployment se exponen como outputs de Terraform:
terraform output arm_storage_account_name
terraform output arm_blob_endpoint
terraform output arm_sku_name
```

### 📌 Idea clave para los alumnos

> **No son competidores — son complementarios.** Muchas empresas usan **Terraform como capa principal** y embeben **ARM templates puntuales** vía `azurerm_resource_group_template_deployment` cuando:
>
> - Microsoft publica una feature solo disponible en ARM (puede tardar semanas en llegar a Terraform).
> - Hay un ARM template de la galería oficial de Azure que ya hace exactamente lo que quieren.
> - Son módulos de **Azure Verified Modules (AVM)** disponibles solo en Bicep/ARM.

### 🆚 Bonus: ¿Y Bicep?

**Bicep** es el lenguaje moderno de Microsoft que **compila a ARM JSON** pero con sintaxis mucho más legible. El mismo Storage Account anterior:

```bicep
resource storageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: 'stdemounirarm2026'
  location: 'swedencentral'
  sku: { name: 'Standard_ZRS' }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: false
  }
}
```

Bicep es la **opción recomendada por Microsoft** para nuevo código IaC nativo de Azure. Internamente compila a ARM JSON. No lo cubrimos aquí, pero el concepto es idéntico al ARM template.

📚 **Referencias oficiales**:
- ARM template structure: https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/syntax
- Microsoft.Storage/storageAccounts schema: https://learn.microsoft.com/en-us/azure/templates/microsoft.storage/storageaccounts
- Terraform `azurerm_resource_group_template_deployment`: https://github.com/hashicorp/terraform-provider-azurerm/blob/main/website/docs/r/resource_group_template_deployment.html.markdown

---

*Última revisión: mayo 2026 · Roberto Arocha García · UNIR — Módulo 3. Azure*
