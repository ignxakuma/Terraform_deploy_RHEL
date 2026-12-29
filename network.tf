# ------------------------------------------------------------------------------
# Virtual Network & Subnet
# ------------------------------------------------------------------------------

resource "azurerm_virtual_network" "this" {
  count = local.create_vnet ? 1 : 0

  name                = local.vnet_name
  address_space       = local.vnet_address_space
  location            = local.effective_location
  resource_group_name = local.effective_resource_group_name
  tags                = local.tags
}

resource "azurerm_subnet" "this" {
  count = local.create_subnet ? 1 : 0

  name                 = local.subnet_name
  resource_group_name  = local.effective_resource_group_name
  virtual_network_name = local.effective_vnet_name
  address_prefixes     = local.subnet_address_prefixes

  lifecycle {
    precondition {
      condition     = local.create_vnet || var.vnet_name != null
      error_message = "When create_vnet is false and create_subnet is true, you must specify an existing vnet_name."
    }
  }
}

# ------------------------------------------------------------------------------
# Public IP
# ------------------------------------------------------------------------------

resource "azurerm_public_ip" "this" {
  count = local.create_public_ip ? 1 : 0

  name                = local.public_ip_name
  resource_group_name = local.effective_resource_group_name
  location            = local.effective_location
  allocation_method   = local.public_ip_allocation_method
  sku                 = local.public_ip_sku
  zones               = local.public_ip_zones
  tags                = local.tags

  lifecycle {
    precondition {
      condition     = local.public_ip_sku == "Basic" || local.public_ip_allocation_method == "Static"
      error_message = "Standard and StandardV2 SKU Public IP addresses require public_ip_allocation_method to be \"Static\"."
    }
  }
}

# ------------------------------------------------------------------------------
# Network Interface & NSG Association
# ------------------------------------------------------------------------------

resource "azurerm_network_interface" "this" {
  name                           = local.nic_name
  location                       = local.effective_location
  resource_group_name            = local.effective_resource_group_name
  accelerated_networking_enabled = local.accelerated_networking_enabled
  ip_forwarding_enabled          = local.ip_forwarding_enabled
  tags                           = local.tags

  ip_configuration {
    name                          = local.nic_ip_configuration_name
    subnet_id                     = local.effective_subnet_id
    private_ip_address_allocation = local.private_ip_address_allocation
    private_ip_address            = local.private_ip_address
    public_ip_address_id          = local.effective_public_ip_id
  }

  lifecycle {
    precondition {
      condition     = local.create_resource_group || (var.resource_group_name != null && length(trimspace(var.resource_group_name)) > 0)
      error_message = "When create_resource_group is false, an existing resource_group_name must be provided."
    }

    precondition {
      condition     = local.create_subnet || (var.subnet_id != null && length(trimspace(var.subnet_id)) > 0)
      error_message = "Either create_subnet must be true or an existing subnet_id must be provided."
    }

    precondition {
      condition     = !(local.create_subnet && var.subnet_id != null)
      error_message = "Do not set create_subnet = true when providing an existing subnet_id (would create an unused subnet)."
    }

    precondition {
      condition     = !(local.create_public_ip && var.public_ip_id != null)
      error_message = "Do not set create_public_ip = true when providing an existing public_ip_id (would create an unused public IP)."
    }

    precondition {
      condition     = !(local.create_nsg && var.nsg_id != null)
      error_message = "Do not set create_nsg = true when providing an existing nsg_id (would create an unused NSG)."
    }

    precondition {
      condition     = local.private_ip_address_allocation != "Static" || (local.private_ip_address != null && length(trimspace(local.private_ip_address)) > 0)
      error_message = "private_ip_address must be provided when private_ip_address_allocation is \"Static\"."
    }
  }
}

resource "azurerm_network_interface_security_group_association" "this" {
  count = local.associate_nsg ? 1 : 0

  network_interface_id      = azurerm_network_interface.this.id
  network_security_group_id = local.effective_nsg_id
}
