# ------------------------------------------------------------------------------
# Additional Managed Data Disks (Optional)
# ------------------------------------------------------------------------------

resource "azurerm_managed_disk" "data" {
  for_each = local.data_disks

  name                 = "${local.vm_name}-${each.key}"
  location             = local.effective_location
  resource_group_name  = local.effective_resource_group_name
  storage_account_type = each.value.storage_account_type
  create_option        = each.value.create_option
  disk_size_gb         = each.value.disk_size_gb
  zone                 = each.value.zone
  tags                 = local.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  for_each = local.data_disks

  managed_disk_id    = azurerm_managed_disk.data[each.key].id
  virtual_machine_id = azurerm_linux_virtual_machine.this.id
  lun                = each.value.lun
  caching            = each.value.caching
}
