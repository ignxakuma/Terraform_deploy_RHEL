terraform {
  required_version = ">= 1.3.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "> 5.0.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# Shared networking created once and reused across all VMs in the for_each loop
resource "azurerm_resource_group" "shared" {
  name     = "shared-rhel-vms-rg"
  location = "eastus"
  tags = {
    Env       = "Dev"
    ManagedBy = "Terraform"
  }
}

resource "azurerm_virtual_network" "shared" {
  name                = "shared-rhel-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.shared.location
  resource_group_name = azurerm_resource_group.shared.name
  tags = {
    Env       = "Dev"
    ManagedBy = "Terraform"
  }
}

resource "azurerm_subnet" "shared" {
  name                 = "app-subnet"
  resource_group_name  = azurerm_resource_group.shared.name
  virtual_network_name = azurerm_virtual_network.shared.name
  address_prefixes     = ["10.0.1.0/24"]
}

locals {
  vms = {
    web-01 = {
      vm_size          = "Standard_B1s"
      create_public_ip = true
      os_disk_size_gb  = 64
    }
    web-02 = {
      vm_size          = "Standard_B2s"
      create_public_ip = true
    }
    app-01 = {
      vm_size          = "Standard_D2s_v5"
      create_public_ip = false
      data_disks = {
        data01 = {
          disk_size_gb = 128
          lun          = 0
        }
      }
    }
  }
}

module "rhel_vms" {
  source   = "../.."
  for_each = local.vms

  name                 = each.key
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")

  # Reuse shared RG, VNet, and Subnet.
  # Setting create_* = false explicitly prevents plan-time unknown count errors
  # when subnet_id references a resource created in the same apply.
  create_resource_group = false
  resource_group_name   = azurerm_resource_group.shared.name
  location              = azurerm_resource_group.shared.location

  create_vnet   = false
  create_subnet = false
  subnet_id     = azurerm_subnet.shared.id

  # Per-VM optional overrides (null falls back to locals.tf defaults inside the module)
  vm_size          = try(each.value.vm_size, null)
  create_public_ip = try(each.value.create_public_ip, null)
  os_disk_size_gb  = try(each.value.os_disk_size_gb, null)
  data_disks       = try(each.value.data_disks, null)
}
