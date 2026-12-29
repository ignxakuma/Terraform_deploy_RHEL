output "resource_group_name" {
  description = "Name of the resource group containing the VM stack."
  value       = local.effective_resource_group_name
}

output "resource_group_id" {
  description = "ID of the created resource group, or null when reusing an existing resource group."
  value       = local.create_resource_group ? azurerm_resource_group.this[0].id : null
}

output "location" {
  description = "Azure region where the VM stack is deployed."
  value       = local.effective_location
}

output "vnet_id" {
  description = "ID of the created virtual network, or null when not created by this module."
  value       = local.create_vnet ? azurerm_virtual_network.this[0].id : null
}

output "vnet_name" {
  description = "Name of the created virtual network, var.vnet_name if provided, or null when reusing an existing subnet without vnet_name."
  value       = local.effective_vnet_name
}

output "subnet_id" {
  description = "ID of the subnet attached to the VM NIC."
  value       = local.effective_subnet_id
}

output "nsg_id" {
  description = "ID of the network security group associated with the VM NIC, or null if none."
  value       = local.effective_nsg_id
}

output "public_ip_id" {
  description = "ID of the public IP attached to the VM NIC, or null if none."
  value       = local.effective_public_ip_id
}

output "public_ip_address" {
  description = "Allocated public IP address when created by this module, or null otherwise."
  value       = local.create_public_ip ? azurerm_public_ip.this[0].ip_address : null
}

output "nic_id" {
  description = "ID of the VM network interface."
  value       = azurerm_network_interface.this.id
}

output "private_ip_address" {
  description = "Private IP address assigned to the VM network interface."
  value       = azurerm_network_interface.this.private_ip_address
}

output "storage_account_id" {
  description = "ID of the created storage account, or null when not created."
  value       = local.create_storage_account ? azurerm_storage_account.this[0].id : null
}

output "storage_account_name" {
  description = "Name of the created storage account, or null when not created."
  value       = local.create_storage_account ? azurerm_storage_account.this[0].name : null
}

output "storage_account_primary_blob_endpoint" {
  description = "Primary blob endpoint of the created storage account, or null when not created."
  value       = local.create_storage_account ? azurerm_storage_account.this[0].primary_blob_endpoint : null
}

output "vm_id" {
  description = "Resource ID of the Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this.id
}

output "vm_name" {
  description = "Name of the Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this.name
}

output "vm_identity" {
  description = "Managed identity block assigned to the virtual machine."
  value       = azurerm_linux_virtual_machine.this.identity
}

output "data_disk_ids" {
  description = "Map of additional managed data disk keys to their resource IDs."
  value       = { for k, disk in azurerm_managed_disk.data : k => disk.id }
}
