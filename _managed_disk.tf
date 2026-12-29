# ------------------------------------------------------------------------------
# Optional Managed Data Disks & Attachments
# ------------------------------------------------------------------------------

resource "azurerm_managed_disk" "data" {
  for_each = local.data_disks

  name                          = each.value.name
  location                      = local.effective_location
  resource_group_name           = local.effective_resource_group_name
  storage_account_type          = each.value.storage_account_type
  create_option                 = each.value.create_option
  disk_size_gb                  = each.value.disk_size_gb
  zone                          = each.value.zone
  public_network_access_enabled = each.value.public_network_access_enabled
  network_access_policy         = each.value.network_access_policy
  tags                          = local.tags

  lifecycle {
    ignore_changes = [
      tags["availability"],
      tags["integrity"],
      tags["confidentiality"],
      tags["traceability"],
      tags["spoke_type"],
    ]
  }
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  for_each = local.data_disks

  managed_disk_id    = azurerm_managed_disk.data[each.key].id
  virtual_machine_id = azurerm_linux_virtual_machine.this[local.vm_key].id
  lun                = each.value.lun
  caching            = each.value.caching
}
