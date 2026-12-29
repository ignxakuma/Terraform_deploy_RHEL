# ------------------------------------------------------------------------------
# Resource Group
# ------------------------------------------------------------------------------

resource "azurerm_resource_group" "this" {
  for_each = local.resource_group_map

  name     = each.value
  location = local.location
  tags     = local.tags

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
