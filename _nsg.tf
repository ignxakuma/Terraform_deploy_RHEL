# ------------------------------------------------------------------------------
# Network Security Group & Rules
# ------------------------------------------------------------------------------

resource "azurerm_network_security_group" "this" {
  for_each = local.nsg_map

  name                = each.value
  location            = local.effective_location
  resource_group_name = local.effective_resource_group_name
  tags                = local.tags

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

resource "azurerm_network_security_rule" "this" {
  for_each = local.create_nsg ? local.virtual_machine.nsg_rules : {}

  name                         = each.key
  priority                     = each.value.priority
  direction                    = each.value.direction
  access                       = each.value.access
  protocol                     = each.value.protocol
  source_port_range            = each.value.source_port_range
  source_port_ranges           = each.value.source_port_ranges
  destination_port_range       = each.value.destination_port_range
  destination_port_ranges      = each.value.destination_port_ranges
  source_address_prefix        = each.value.source_address_prefix
  source_address_prefixes      = each.value.source_address_prefixes
  destination_address_prefix   = each.value.destination_address_prefix
  destination_address_prefixes = each.value.destination_address_prefixes
  description                  = each.value.description
  resource_group_name          = local.effective_resource_group_name
  network_security_group_name  = azurerm_network_security_group.this[local.nsg_map_key].name
}
