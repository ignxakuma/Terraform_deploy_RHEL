# ------------------------------------------------------------------------------
# Virtual Network & Subnet
# ------------------------------------------------------------------------------

resource "azurerm_virtual_network" "this" {
  for_each = local.vnet_map

  name                = each.value
  address_space       = local.virtual_machine.vnet_address_space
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

resource "azurerm_subnet" "this" {
  for_each = local.subnet_map

  name                 = each.value
  resource_group_name  = local.effective_resource_group_name
  virtual_network_name = local.effective_vnet_name
  address_prefixes     = local.virtual_machine.subnet_address_prefixes

  lifecycle {
    precondition {
      condition     = local.create_vnet || local.effective_vnet_name != null
      error_message = "When create_vnet is false and create_subnet is true, provide virtual_machine.vnet_name or a virtual_network map entry."
    }
  }
}

# ------------------------------------------------------------------------------
# Public IP (Disabled by Default — Private Networking Standard)
# ------------------------------------------------------------------------------

resource "azurerm_public_ip" "this" {
  for_each = local.public_ip_map

  name                = each.value
  resource_group_name = local.effective_resource_group_name
  location            = local.effective_location
  allocation_method   = local.virtual_machine.public_ip_allocation
  sku                 = local.virtual_machine.public_ip_sku
  zones               = local.public_ip_zones
  tags                = local.tags

  lifecycle {
    precondition {
      condition     = local.virtual_machine.public_ip_sku == "Basic" || local.virtual_machine.public_ip_allocation == "Static"
      error_message = "Standard and StandardV2 SKU Public IP addresses require public_ip_allocation_method to be \"Static\"."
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

# ------------------------------------------------------------------------------
# Network Interface & NSG Association
# ------------------------------------------------------------------------------

resource "azurerm_network_interface" "this" {
  for_each = local.nic_map

  name                           = each.value
  location                       = local.effective_location
  resource_group_name            = local.effective_resource_group_name
  accelerated_networking_enabled = local.virtual_machine.accelerated_networking_enabled
  ip_forwarding_enabled          = local.virtual_machine.ip_forwarding_enabled
  tags                           = local.tags

  ip_configuration {
    name                          = local.virtual_machine.nic_ip_config_name
    subnet_id                     = local.effective_subnet_id
    private_ip_address_allocation = local.virtual_machine.private_ip_allocation
    private_ip_address            = local.virtual_machine.private_ip_address
    public_ip_address_id          = local.effective_public_ip_id
  }

  lifecycle {
    precondition {
      condition     = local.create_resource_group || (local.virtual_machine.resource_group_name != null && length(trimspace(local.virtual_machine.resource_group_name)) > 0)
      error_message = "When create_resource_group is false, provide virtual_machine.resource_group_name or a resource_group map entry."
    }

    precondition {
      condition     = local.create_subnet || (local.effective_subnet_id != null && length(trimspace(local.effective_subnet_id)) > 0)
      error_message = "Either create_subnet must be true or an existing subnet_id (directly or via virtual_network map) must be provided."
    }

    precondition {
      condition     = !(local.create_subnet && try(var.virtual_machine.subnet_id, null) != null)
      error_message = "Do not set create_subnet = true when providing an existing virtual_machine.subnet_id."
    }

    precondition {
      condition     = !(local.create_public_ip && local.virtual_machine.public_ip_id != null)
      error_message = "Do not set create_public_ip = true when providing an existing virtual_machine.public_ip_id."
    }

    precondition {
      condition     = !(local.create_nsg && local.virtual_machine.nsg_id != null)
      error_message = "Do not set create_nsg = true when providing an existing virtual_machine.nsg_id."
    }

    precondition {
      condition     = local.virtual_machine.private_ip_allocation != "Static" || (local.virtual_machine.private_ip_address != null && length(trimspace(local.virtual_machine.private_ip_address)) > 0)
      error_message = "virtual_machine.private_ip_address must be provided when private_ip_address_allocation is \"Static\"."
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

resource "azurerm_network_interface_security_group_association" "this" {
  for_each = local.nsg_assoc_map

  network_interface_id      = azurerm_network_interface.this[each.key].id
  network_security_group_id = local.effective_nsg_id
}
