# ------------------------------------------------------------------------------
# Linux Virtual Machine (RHEL)
# ------------------------------------------------------------------------------

resource "azurerm_linux_virtual_machine" "this" {
  for_each = local.vm_map

  name                            = each.value.name
  computer_name                   = each.value.computer_name
  resource_group_name             = local.effective_resource_group_name
  location                        = local.effective_location
  size                            = each.value.size
  zone                            = each.value.zone
  admin_username                  = each.value.admin_username
  admin_password                  = each.value.admin_password
  disable_password_authentication = each.value.disable_password_authentication
  provision_vm_agent              = each.value.provision_vm_agent
  custom_data                     = each.value.custom_data
  source_image_id                 = each.value.source_image_id
  tags                            = local.tags

  network_interface_ids = [
    azurerm_network_interface.this[local.nic_map_key].id,
  ]

  dynamic "admin_ssh_key" {
    for_each = each.value.admin_ssh_public_key != null ? [1] : []
    content {
      username   = each.value.admin_username
      public_key = each.value.admin_ssh_public_key
    }
  }

  os_disk {
    name                      = each.value.os_disk.name
    caching                   = each.value.os_disk.caching
    storage_account_type      = each.value.os_disk.storage_account_type
    disk_size_gb              = each.value.os_disk.disk_size_gb
    write_accelerator_enabled = each.value.os_disk.write_accelerator_enabled
  }

  dynamic "source_image_reference" {
    for_each = each.value.source_image_id == null ? [each.value.source_image_reference] : []
    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  dynamic "boot_diagnostics" {
    for_each = each.value.enable_boot_diagnostics ? [1] : []
    content {
      storage_account_uri = local.effective_boot_diagnostics_storage_uri
    }
  }

  identity {
    type         = each.value.identity.type
    identity_ids = can(regex("UserAssigned", each.value.identity.type)) && length(each.value.identity.identity_ids) > 0 ? each.value.identity.identity_ids : null
  }

  lifecycle {
    precondition {
      condition     = !each.value.disable_password_authentication || (each.value.admin_ssh_public_key != null && length(trimspace(each.value.admin_ssh_public_key)) > 0)
      error_message = "admin_ssh_public_key must be provided and non-empty when disable_password_authentication is true."
    }

    precondition {
      condition     = each.value.disable_password_authentication || (each.value.admin_password != null && length(trimspace(each.value.admin_password)) > 0)
      error_message = "admin_password must be provided and non-empty when disable_password_authentication is false."
    }

    precondition {
      condition     = !can(regex("UserAssigned", each.value.identity.type)) || length(each.value.identity.identity_ids) > 0
      error_message = "virtual_machine.identity.identity_ids must contain at least one ID when identity.type includes UserAssigned."
    }

    precondition {
      condition     = each.value.identity.type != "SystemAssigned" || length(each.value.identity.identity_ids) == 0
      error_message = "virtual_machine.identity.identity_ids must be empty when identity.type is \"SystemAssigned\"."
    }

    precondition {
      condition     = length(each.value.computer_name) > 0
      error_message = "Derived or provided computer_name must contain at least one alphanumeric character."
    }

    ignore_changes = [
      tags["availability"],
      tags["integrity"],
      tags["confidentiality"],
      tags["traceability"],
      tags["spoke_type"],
    ]
  }
}
