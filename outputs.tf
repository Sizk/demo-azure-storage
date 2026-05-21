# =============================================================================
# Outputs — DEMO Azure Storage UNIR
# =============================================================================

output "resource_group_name" {
  description = "Resource Group donde está toda la demo"
  value       = azurerm_resource_group.demo.name
}

output "storage_account_name" {
  description = "Nombre de la Storage Account"
  value       = azurerm_storage_account.demo.name
}

output "blob_container_name" {
  description = "Container privado de blobs"
  value       = azurerm_storage_container.blobs.name
}

output "files_share_name" {
  description = "Azure Files share (SMB)"
  value       = azurerm_storage_share.files.name
}

output "queue_name" {
  description = "Azure Queue para mensajería"
  value       = azurerm_storage_queue.queue.name
}

output "table_name" {
  description = "Azure Table NoSQL"
  value       = azurerm_storage_table.table.name
}

output "storage_account_key" {
  description = "Clave primaria (úsala en demos, NUNCA en producción real)"
  value       = azurerm_storage_account.demo.primary_access_key
  sensitive   = true
}

output "blob_endpoint" {
  description = "Endpoint HTTPS del servicio Blob"
  value       = azurerm_storage_account.demo.primary_blob_endpoint
}

output "files_smb_endpoint" {
  description = "Ruta SMB para montar desde Windows/macOS/Linux"
  value       = "\\\\${azurerm_storage_account.demo.name}.file.core.windows.net\\${azurerm_storage_share.files.name}"
}

output "vm_public_ip" {
  description = "IP pública de la VM"
  value       = azurerm_public_ip.demo.ip_address
}

output "vm_ssh" {
  description = "Comando SSH para conectar a la VM"
  value       = "ssh ${var.vm_admin_user}@${azurerm_public_ip.demo.ip_address}"
}

output "portal_url" {
  description = "Enlace directo a la Storage Account en el Azure Portal"
  value       = "https://portal.azure.com/#@/resource${azurerm_storage_account.demo.id}/overview"
}

# ─── Outputs del ARM template (solo si deploy_arm_example=true) ──────────────

output "arm_storage_account_name" {
  description = "Nombre de la Storage Account creada por el ARM template (null si deploy_arm_example=false)"
  value       = var.deploy_arm_example ? jsondecode(azurerm_resource_group_template_deployment.arm_example[0].output_content).storageAccountName.value : null
}

output "arm_blob_endpoint" {
  description = "Endpoint Blob de la Storage Account creada por el ARM template (null si deploy_arm_example=false)"
  value       = var.deploy_arm_example ? jsondecode(azurerm_resource_group_template_deployment.arm_example[0].output_content).blobEndpoint.value : null
}

output "arm_sku_name" {
  description = "Replicación configurada en el ARM template (null si deploy_arm_example=false)"
  value       = var.deploy_arm_example ? jsondecode(azurerm_resource_group_template_deployment.arm_example[0].output_content).skuName.value : null
}
