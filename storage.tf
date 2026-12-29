# ------------------------------------------------------------------------------
# Storage Account (Optional - Boot Diagnostics / General Purpose)
# ------------------------------------------------------------------------------

resource "azurerm_storage_account" "this" {
  count = local.create_storage_account ? 1 : 0

  name                             = local.storage_account_name
  resource_group_name              = local.effective_resource_group_name
  location                         = local.effective_location
  account_tier                     = local.storage_account_tier
  account_replication_type         = local.storage_account_replication_type
  account_kind                     = local.storage_account_kind
  https_traffic_only_enabled       = true
  min_tls_version                  = "TLS1_2"
  allow_nested_items_to_be_public  = false
  cross_tenant_replication_enabled = false
  tags                             = local.tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", local.storage_account_name))
      error_message = "Derived or provided storage_account_name must be 3-24 lowercase alphanumeric characters."
    }
  }
}
