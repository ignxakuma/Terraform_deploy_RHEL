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

module "rhel_vm" {
  source = "../.."

  name                 = "bundle01-dev"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")
}
