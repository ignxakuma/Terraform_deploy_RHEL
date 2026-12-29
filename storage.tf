# ------------------------------------------------------------------------------
# Storage Account (Optional - Boot Diagnostics / General Purpose)
# ------------------------------------------------------------------------------

resource "azurerm_storage_account" "this" {
  count = local.create_storage_account ? 1 : 0

  name                     = local.storage_account_name
  resource_group_name      = local.effective_resource_group_name
  location                 = local.effective_location
  account_tier             = local.storage_account_tier
  account_replication_type = local.storage_account_replication_type
  account_kind             = local.storage_account_kind
  tags                     = local.tags
}
