locals {
  app_name    = "myapp"
  environment = "dev"
  location    = "eastus"

  vms = {
    "${local.environment}-web-01" = {
      name = "${local.app_name}-${local.environment}-web-01"
      size = "Standard_B1s"
      os_disk = {
        disk_size_gb = 64
      }
    }
    "${local.environment}-app-01" = {
      name = "${local.app_name}-${local.environment}-app-01"
      size = "Standard_D2s_v5"
      data_disks = {
        data01 = {
          disk_size_gb = 128
          lun          = 0
        }
      }
    }
  }
}

# Shared ecosystem networking created once and passed via cross-module maps
resource "azurerm_resource_group" "shared" {
  name     = "${local.app_name}-${local.environment}-rg"
  location = local.location
  tags = {
    environment = local.environment
    app_name    = local.app_name
  }
}

resource "azurerm_virtual_network" "shared" {
  name                = "${local.app_name}-${local.environment}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.shared.location
  resource_group_name = azurerm_resource_group.shared.name
  tags = {
    environment = local.environment
    app_name    = local.app_name
  }
}

resource "azurerm_subnet" "shared" {
  name                 = "${local.app_name}-${local.environment}-vm-snet"
  resource_group_name  = azurerm_resource_group.shared.name
  virtual_network_name = azurerm_virtual_network.shared.name
  address_prefixes     = ["10.0.1.0/24"]
}

module "rhel_vms" {
  source   = "../.."
  for_each = local.vms

  APP_NAME             = local.app_name
  ENVIRONMENT          = local.environment
  LOCATION             = local.location
  SPOKE_TYPE           = "private"
  HARDENING_ENABLED    = true
  admin_ssh_public_key = file("~/.ssh/id_ed25519.pub")

  resource_group = {
    Backend = {
      id       = azurerm_resource_group.shared.id
      name     = azurerm_resource_group.shared.name
      location = azurerm_resource_group.shared.location
    }
  }

  virtual_network = {
    "${local.environment}-vnet" = {
      id                  = azurerm_virtual_network.shared.id
      name                = azurerm_virtual_network.shared.name
      resource_group_name = azurerm_resource_group.shared.name
      subnet = {
        "${local.environment}-vm-subnet" = {
          id   = azurerm_subnet.shared.id
          name = azurerm_subnet.shared.name
        }
      }
    }
  }

  virtual_machine = {
    name                  = each.value.name
    size                  = try(each.value.size, null)
    os_disk               = try(each.value.os_disk, null)
    create_resource_group = false
    create_vnet           = false
    create_subnet         = false
    subnet_id             = azurerm_subnet.shared.id
  }

  data_disks = try(each.value.data_disks, {})
}
