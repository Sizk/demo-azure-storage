# =============================================================================
# DEMO Azure Storage — Clase 4 UNIR (Módulo 3. Azure)
# =============================================================================
# Despliega los 4 tipos de Azure Storage en una única Storage Account:
#   1. Blob Container       → demuestra Block Blobs y tiers Hot/Cool/Archive
#   2. File Share (SMB)     → montado en una VM Linux vía cloud-init
#   3. Queue                → mensajería simple
#   4. Table                → NoSQL clave-valor
#
# Adicionalmente:
#   - Lifecycle Management Policy (Hot → Cool → Archive → Delete)
#   - Soft-delete + Versioning + Change Feed (protección de datos)
#   - VM Ubuntu 24.04 ARM64 (Standard_B2pts_v2 - ARM Ampere Altra, free tier)
#     que monta el File Share en /mnt/azfiles
#
# Optimizaciones de coste:
#   - Region Sweden Central → 3 AZ disponibles, energía mayoritariamente renovable
#   - VM B2pts_v2 ARM       → Free tier 750h/mes 12 meses (cuentas nuevas)
#   - Storage LRS           → 5 GB Blob + 100 GB Files free 12 meses
#   - HDD OS disk           → ~0,002 €/h (más barato que Premium SSD)
#
# Referencias oficiales:
#   - Azure Free Services:    https://azure.microsoft.com/en-us/pricing/free-services/
#   - Bpsv2 (ARM) series:     https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/bpsv2-series
#   - Ubuntu Azure images:    https://documentation.ubuntu.com/azure/en/latest/azure-how-to/instances/find-ubuntu-images/
# =============================================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.9"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  subscription_id = var.subscription_id
}

# ─── Resource Group ──────────────────────────────────────────────────────────
resource "azurerm_resource_group" "demo" {
  name     = var.resource_group_name
  location = var.location

  tags = local.common_tags
}

locals {
  common_tags = {
    environment = "demo"
    course      = "UNIR-Modulo3-Azure"
    topic       = "storage"
    owner       = var.vm_admin_user
  }
}

# ─── Storage Account ─────────────────────────────────────────────────────────
# StorageV2 (GPv2) + Standard + LRS + Hot.
# Free tier: 5 GB Blob LRS Hot + 100 GB Files LRS free durante 12 meses.
# Para producción: subir a ZRS como mínimo y considerar GRS/RA-GZRS.
resource "azurerm_storage_account" "demo" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.demo.name
  location                 = azurerm_resource_group.demo.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  access_tier              = "Hot"

  # Hardening básico (buenas prácticas Microsoft Defender for Storage)
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  # Protección de datos: soft-delete + versioning + change feed
  blob_properties {
    versioning_enabled  = true
    change_feed_enabled = true

    delete_retention_policy {
      days = 7 # restaura blobs borrados durante 7 días
    }

    container_delete_retention_policy {
      days = 7 # restaura containers borrados durante 7 días
    }
  }

  tags = local.common_tags
}

# Espera para que la Storage Account propague antes de crear hijos.
# Mitiga errores intermitentes "AuthorizationFailure" en algunas regiones.
resource "time_sleep" "wait_storage" {
  depends_on      = [azurerm_storage_account.demo]
  create_duration = "30s"
}

# ─── 1. Blob Container ───────────────────────────────────────────────────────
resource "azurerm_storage_container" "blobs" {
  name                  = "demo-blobs"
  storage_account_id    = azurerm_storage_account.demo.id
  container_access_type = "private"
  depends_on            = [time_sleep.wait_storage]
}

# ─── Lifecycle Management Policy ─────────────────────────────────────────────
# Demuestra automatización de tiers — sin código, sin scripts.
# Hot → Cool a los 30 días, Cool → Archive a los 90, Delete al año.
resource "azurerm_storage_management_policy" "lifecycle" {
  storage_account_id = azurerm_storage_account.demo.id

  rule {
    name    = "demo-blobs-tiering"
    enabled = true

    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["demo-blobs/"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than    = 30
        tier_to_archive_after_days_since_modification_greater_than = 90
        delete_after_days_since_modification_greater_than          = 365
      }
      snapshot {
        delete_after_days_since_creation_greater_than = 90
      }
      version {
        delete_after_days_since_creation = 60
      }
    }
  }

  depends_on = [time_sleep.wait_storage]
}

# ─── 2. Azure Files Share (SMB) ──────────────────────────────────────────────
# Quota = 1 GiB (mínimo). En modelo Pay-as-you-go solo se paga lo usado.
resource "azurerm_storage_share" "files" {
  name               = "demo-files"
  storage_account_id = azurerm_storage_account.demo.id
  quota              = 1
  enabled_protocol   = "SMB"
  depends_on         = [time_sleep.wait_storage]
}

# ─── 3. Azure Queue ──────────────────────────────────────────────────────────
resource "azurerm_storage_queue" "queue" {
  name               = "demo-queue"
  storage_account_id = azurerm_storage_account.demo.id
  depends_on         = [time_sleep.wait_storage]
}

# ─── 4. Azure Table ──────────────────────────────────────────────────────────
# Nota: a fecha mayo 2026, azurerm_storage_table todavía solo acepta
# storage_account_name. La migración a storage_account_id está pendiente
# (ver: https://github.com/hashicorp/terraform-provider-azurerm/issues/27942).
resource "azurerm_storage_table" "table" {
  name                 = "demoTable"
  storage_account_name = azurerm_storage_account.demo.name
  depends_on           = [time_sleep.wait_storage]
}

# ─── VM Ubuntu que monta el Azure Files Share vía SMB ────────────────────────
# Caso de uso real: lift & shift de aplicaciones legacy con \\fileserver\share.
# VM size = Standard_B2pts_v2 por defecto:
#   - ARM Ampere Altra @ 3.0 GHz, 2 vCPU, 1 GiB RAM, burstable
#   - FREE TIER: 750 horas/mes durante 12 meses (cuentas nuevas)
#   - Fuera de free tier: ~0,005-0,008 €/h
#   - Requiere imagen ARM64 (sku = "server-arm64")
# Ver variables.tf para alternativas (B2ats_v2 AMD x86_64, B2ps_v2 8 GiB, etc.)

resource "azurerm_virtual_network" "demo" {
  name                = "vnet-demo"
  resource_group_name = azurerm_resource_group.demo.name
  location            = azurerm_resource_group.demo.location
  address_space       = ["10.0.0.0/16"]
  tags                = local.common_tags
}

resource "azurerm_subnet" "demo" {
  name                 = "subnet-demo"
  resource_group_name  = azurerm_resource_group.demo.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "demo" {
  name                = "pip-demo"
  resource_group_name = azurerm_resource_group.demo.name
  location            = azurerm_resource_group.demo.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}

resource "azurerm_network_security_group" "demo" {
  name                = "nsg-demo"
  resource_group_name = azurerm_resource_group.demo.name
  location            = azurerm_resource_group.demo.location

  security_rule {
    name                       = "SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = local.common_tags
}

resource "azurerm_network_interface" "demo" {
  name                = "nic-demo"
  resource_group_name = azurerm_resource_group.demo.name
  location            = azurerm_resource_group.demo.location

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.demo.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.demo.id
  }

  tags = local.common_tags
}

resource "azurerm_network_interface_security_group_association" "demo" {
  network_interface_id      = azurerm_network_interface.demo.id
  network_security_group_id = azurerm_network_security_group.demo.id
}

resource "azurerm_linux_virtual_machine" "demo" {
  name                  = "vm-demo-storage"
  resource_group_name   = azurerm_resource_group.demo.name
  location              = azurerm_resource_group.demo.location
  size                  = var.vm_size
  admin_username        = var.vm_admin_user
  network_interface_ids = [azurerm_network_interface.demo.id]

  admin_ssh_key {
    username   = var.vm_admin_user
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  # Ubuntu 24.04 LTS Gen2 (ARM64)
  # URN oficial Canonical: Canonical:ubuntu-24_04-lts:server-arm64:latest
  # Para imagen AMD x86_64 cambiar a sku = "server"
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server-arm64"
    version   = "latest"
  }

  # cloud-init: instala cifs-utils y monta el Azure Files share en /mnt/azfiles
  custom_data = base64encode(templatefile("${path.module}/cloud-init.tpl", {
    storage_account_name = azurerm_storage_account.demo.name
    storage_account_key  = azurerm_storage_account.demo.primary_access_key
    share_name           = azurerm_storage_share.files.name
  }))

  tags = local.common_tags
}

# ─── ARM Template Deployment (opcional - solo si var.deploy_arm_example=true) ─
# Ilustra la integración Terraform ↔ ARM templates:
#   - El ARM template (arm-template.json) se ejecuta como un sub-deployment.
#   - Crea una segunda Storage Account con replicación ZRS y un container.
#   - Sus outputs se exponen como un Terraform output (output_content).
#
# Para activarlo:  terraform apply -var deploy_arm_example=true
# Para desplegarlo de forma standalone (sin Terraform):
#   az deployment group create --resource-group rg-demo-storage \
#     --template-file arm-template.json \
#     --parameters @arm-template.parameters.json
#
# Referencia oficial Terraform:
#   https://github.com/hashicorp/terraform-provider-azurerm/blob/main/website/docs/r/resource_group_template_deployment.html.markdown
resource "azurerm_resource_group_template_deployment" "arm_example" {
  count = var.deploy_arm_example ? 1 : 0

  name                = "demo-storage-arm-deployment"
  resource_group_name = azurerm_resource_group.demo.name
  deployment_mode     = "Incremental" # nunca usar "Complete" en demo (borraría recursos no listados)

  template_content = file("${path.module}/arm-template.json")

  parameters_content = jsonencode({
    "storageAccountName" = { value = var.arm_storage_account_name }
    "location"           = { value = var.location }
    "containerName"      = { value = var.arm_container_name }
    "skuName"            = { value = var.arm_sku_name }
    "accessTier"         = { value = "Hot" }
  })

  tags = local.common_tags
}
