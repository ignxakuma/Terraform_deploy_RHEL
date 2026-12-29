# ------------------------------------------------------------------------------
# Linux Virtual Machine
# ------------------------------------------------------------------------------

resource "azurerm_linux_virtual_machine" "this" {
  name                            = local.vm_name
  computer_name                   = local.computer_name
  resource_group_name             = local.effective_resource_group_name
  location                        = local.effective_location
  size                            = local.vm_size
  zone                            = local.zone
  admin_username                  = local.admin_username
  admin_password                  = local.admin_password
  disable_password_authentication = local.disable_password_authentication
  provision_vm_agent              = local.provision_vm_agent
  custom_data                     = local.custom_data
  source_image_id                 = local.source_image_id
  tags                            = local.tags

  network_interface_ids = [
    azurerm_network_interface.this.id,
  ]

  dynamic "admin_ssh_key" {
    for_each = local.admin_ssh_public_key != null ? [1] : []
    content {
      username   = local.admin_username
      public_key = local.admin_ssh_public_key
    }
  }

  os_disk {
    name                      = local.os_disk_name
    caching                   = local.os_disk_caching
    storage_account_type      = local.os_disk_storage_account_type
    disk_size_gb              = local.os_disk_size_gb
    write_accelerator_enabled = local.os_disk_write_accelerator_enabled
  }

  dynamic "source_image_reference" {
    for_each = local.source_image_id == null ? [local.source_image_reference] : []
    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  dynamic "boot_diagnostics" {
    for_each = local.enable_boot_diagnostics ? [1] : []
    content {
      storage_account_uri = local.effective_boot_diagnostics_storage_account_uri
    }
  }

  dynamic "identity" {
    for_each = local.identity_type != null ? [1] : []
    content {
      type         = local.identity_type
      identity_ids = can(regex("UserAssigned", local.identity_type)) && length(local.identity_ids) > 0 ? local.identity_ids : null
    }
  }

  lifecycle {
    precondition {
      condition     = !local.disable_password_authentication || (local.admin_ssh_public_key != null && length(trimspace(local.admin_ssh_public_key)) > 0)
      error_message = "admin_ssh_public_key must be provided and non-empty when disable_password_authentication is true."
    }

    precondition {
      condition     = local.disable_password_authentication || (local.admin_password != null && length(trimspace(local.admin_password)) > 0)
      error_message = "admin_password must be provided and non-empty when disable_password_authentication is false."
    }

    precondition {
      condition     = local.identity_type == null || !can(regex("UserAssigned", local.identity_type)) || length(local.identity_ids) > 0
      error_message = "identity_ids must contain at least one User Assigned Identity ID when identity_type includes UserAssigned."
    }

    precondition {
      condition     = local.identity_type != "SystemAssigned" || length(local.identity_ids) == 0
      error_message = "identity_ids must be empty when identity_type is \"SystemAssigned\"."
    }

    precondition {
      condition     = length(local.computer_name) > 0
      error_message = "Derived or provided computer_name must contain at least one alphanumeric character."
    }
  }
}
