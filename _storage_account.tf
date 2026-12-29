# ------------------------------------------------------------------------------
# Optional Storage Account (Boot Diagnostics / General Purpose)
# ------------------------------------------------------------------------------

resource "azurerm_storage_account" "this" {
  for_each = local.storage_account_map

  name                             = each.value.name
  resource_group_name              = local.effective_resource_group_name
  location                         = local.effective_location
  account_tier                     = each.value.account_tier
  account_replication_type         = each.value.account_replication_type
  account_kind                     = each.value.account_kind
  https_traffic_only_enabled       = true
  min_tls_version                  = "TLS1_2"
  allow_nested_items_to_be_public  = false
  cross_tenant_replication_enabled = false
  public_network_access_enabled    = each.value.public_network_access_enabled
  shared_access_key_enabled        = each.value.shared_access_key_enabled
  tags                             = local.tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", each.value.name))
      error_message = "Derived or provided storage_account.name must be 3-24 lowercase alphanumeric characters."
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
