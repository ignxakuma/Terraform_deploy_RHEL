# ------------------------------------------------------------------------------
# Primary Resource Outputs
# ------------------------------------------------------------------------------

output "id" {
  description = "Resource ID of the primary Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this[local.vm_key].id
}

output "name" {
  description = "Name of the primary Linux virtual machine."
  value       = azurerm_linux_virtual_machine.this[local.vm_key].name
}

output "location" {
  description = "Azure region where the Linux virtual machine is deployed."
  value       = azurerm_linux_virtual_machine.this[local.vm_key].location
}

# ------------------------------------------------------------------------------
# Collection Output (keyed by ${environment}-${name})
# ------------------------------------------------------------------------------

output "virtual_machine" {
  description = "Map keyed by <environment>-<name> containing id, name, location, private_ip_address, public_ip_address, and identity."
  value = {
    (local.vm_key) = {
      id                 = azurerm_linux_virtual_machine.this[local.vm_key].id
      name               = azurerm_linux_virtual_machine.this[local.vm_key].name
      location           = azurerm_linux_virtual_machine.this[local.vm_key].location
      private_ip_address = azurerm_network_interface.this[local.nic_map_key].private_ip_address
      public_ip_address  = local.create_public_ip ? azurerm_public_ip.this[local.pip_map_key].ip_address : null
      identity           = azurerm_linux_virtual_machine.this[local.vm_key].identity
    }
  }
}

# ------------------------------------------------------------------------------
# Supporting Resource Outputs
# ------------------------------------------------------------------------------

output "resource_group_id" {
  description = "ID of the created or looked-up resource group, or null if unavailable."
  value       = local.effective_resource_group_id
}

output "resource_group_name" {
  description = "Name of the resource group containing the VM stack."
  value       = local.effective_resource_group_name
}

output "virtual_network_id" {
  description = "ID of the created or looked-up virtual network, or null if unavailable."
  value       = local.effective_vnet_id
}

output "virtual_network_name" {
  description = "Name of the created or provided virtual network, or null when reusing a subnet without vnet_name."
  value       = local.effective_vnet_name
}

output "subnet_id" {
  description = "ID of the subnet attached to the VM network interface."
  value       = local.effective_subnet_id
}

output "network_security_group_id" {
  description = "ID of the network security group associated with the VM NIC, or null if none."
  value       = local.effective_nsg_id
}

output "network_interface_id" {
  description = "ID of the VM network interface."
  value       = azurerm_network_interface.this[local.nic_map_key].id
}

output "private_ip_address" {
  description = "Private IP address assigned to the VM network interface."
  value       = azurerm_network_interface.this[local.nic_map_key].private_ip_address
}

output "public_ip_id" {
  description = "ID of the public IP attached to the VM NIC, or null when disabled."
  value       = local.effective_public_ip_id
}

output "public_ip_address" {
  description = "Allocated public IP address when created by this module, or null otherwise."
  value       = local.create_public_ip ? azurerm_public_ip.this[local.pip_map_key].ip_address : null
}

output "storage_account_id" {
  description = "ID of the optional storage account, or null when disabled."
  value       = local.storage_account.enabled ? azurerm_storage_account.this[local.storage_account_key].id : null
}

output "storage_account_name" {
  description = "Name of the optional storage account, or null when disabled."
  value       = local.storage_account.enabled ? azurerm_storage_account.this[local.storage_account_key].name : null
}

output "storage_account_primary_blob_endpoint" {
  description = "Primary blob endpoint of the optional storage account, or null when disabled."
  value       = local.storage_account.enabled ? azurerm_storage_account.this[local.storage_account_key].primary_blob_endpoint : null
}

output "data_disks" {
  description = "Map of additional managed data disks keyed by <environment>-<disk_key> containing id, name, and lun."
  value = {
    for k, disk in azurerm_managed_disk.data : k => {
      id   = disk.id
      name = disk.name
      lun  = local.data_disks[k].lun
    }
  }
}

output "private_endpoint_config" {
  description = "Canonical private endpoint map ready for the shared terraform-module-privateEndpoint module."
  value       = local.private_endpoint
}

output "diagnostic_setting_config" {
  description = "Canonical diagnostic setting object ready for the shared terraform-module-diagnosticSetting module."
  value       = local.diagnostic_setting
}

output "tags" {
  description = "Final merged tags applied to all taggable resources."
  value       = local.tags
}
