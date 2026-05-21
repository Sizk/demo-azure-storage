# =============================================================================
# Variables — DEMO Azure Storage UNIR
# =============================================================================
# Optimizado para Azure Free Tier (12 meses) + Burstable VMs:
#   https://azure.microsoft.com/en-us/pricing/free-services/
#
#   Region   : Sweden Central       (3 AZ disponibles, datacenter sostenible)
#   Compute  : Standard_B2pts_v2    (ARM Ampere Altra, 750 h/mes free 12 meses)
#   Disk     : Standard_LRS HDD     (más barato fuera de free tier)
#   Storage  : 5 GB Blob LRS Hot free 12 meses, 100 GB Files free 12 meses
#   Network  : 15 GB outbound free 12 meses + 100 GB always free
# =============================================================================

variable "subscription_id" {
  description = "ID de la suscripción Azure donde desplegar la demo"
  type        = string
  default     = "6bd8cdfb-6851-450d-977b-dfb5f1124a5a"
}

variable "resource_group_name" {
  description = "Nombre del Resource Group"
  type        = string
  default     = "rg-demo-storage"
}

variable "location" {
  description = <<-EOT
    Región Azure donde desplegar la demo.
    Sweden Central:
      - 3 Availability Zones disponibles (apta para ZRS/GZRS)
      - Datacenter alimentado mayoritariamente con energía renovable
      - Latencia razonable desde España (~50 ms)
      - Soporta Standard_B2pts_v2 (ARM)
  EOT
  type        = string
  default     = "swedencentral"
}

variable "storage_account_name" {
  description = "Nombre único global de la Storage Account (3-24 chars, solo minúsculas y números)"
  type        = string
  default     = "stdemounir2026sc"

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Storage account name debe ser 3-24 caracteres, solo minúsculas y números."
  }
}

variable "vm_admin_user" {
  description = "Usuario admin de la VM"
  type        = string
  default     = "azureuser"
}

variable "vm_size" {
  description = <<-EOT
    Tamaño VM. Por defecto Standard_B2pts_v2 (ARM burstable):
      - ✅ FREE TIER: 750 horas/mes durante 12 meses (cuentas nuevas)
      - 2 vCPU, 1 GiB RAM, ARM Ampere Altra @ 3.0 GHz
      - Coste fuera de free tier: ~0,005-0,008 €/h (~3,7-5,8 €/mes 24x7)
      - Disponible en 20 regiones (incluida Sweden Central)
      - Requiere imagen ARM64 (ver source_image_reference en main.tf)

    Alternativas:
      - Standard_B2ats_v2  → AMD x86_64, también free tier (1 GiB RAM)
      - Standard_B2ps_v2   → ARM 2 vCPU 8 GiB (NO free tier, más holgada)
      - Standard_B2as_v2   → AMD 2 vCPU 8 GiB (NO free tier)
      - Standard_B1s       → AMD x86_64 1 vCPU 1 GiB (legacy)
  EOT
  type        = string
  default     = "Standard_B2pts_v2"
}

variable "ssh_public_key_path" {
  description = "Ruta a la clave pública SSH para acceso a la VM (RSA, Ed25519 o ECDSA)"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

# ─── ARM template (opcional, para mostrar la comparativa con Terraform) ──────

variable "deploy_arm_example" {
  description = <<-EOT
    Si es true, despliega adicionalmente el ARM template (arm-template.json) que
    crea una segunda Storage Account con replicación ZRS y un container.
    Útil para mostrar a los alumnos la diferencia entre IaC con Terraform vs
    ARM templates (formato JSON nativo de Azure).

    Por defecto false para no encarecer la demo.
    Ver README.md sección "Comparativa ARM template vs Terraform".
  EOT
  type        = bool
  default     = false
}

variable "arm_storage_account_name" {
  description = "Nombre único global de la Storage Account creada por el ARM template (3-24 chars, solo minúsculas y números)"
  type        = string
  default     = "stdemounirarm2026"

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.arm_storage_account_name))
    error_message = "ARM Storage account name debe ser 3-24 caracteres, solo minúsculas y números."
  }
}

variable "arm_container_name" {
  description = "Nombre del container que crea el ARM template"
  type        = string
  default     = "demo-arm"
}

variable "arm_sku_name" {
  description = "Tipo de replicación del ARM Storage Account (por defecto ZRS para contrastar con la cuenta principal LRS)"
  type        = string
  default     = "Standard_ZRS"

  validation {
    condition     = contains(["Standard_LRS", "Standard_ZRS", "Standard_GRS", "Standard_RAGRS", "Standard_GZRS", "Standard_RAGZRS"], var.arm_sku_name)
    error_message = "arm_sku_name debe ser uno de: Standard_LRS, Standard_ZRS, Standard_GRS, Standard_RAGRS, Standard_GZRS, Standard_RAGZRS."
  }
}
