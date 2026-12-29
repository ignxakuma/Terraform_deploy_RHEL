# Azure Linux (RHEL) Virtual Machine Terraform Module

Reusable Terraform module that provisions a complete Azure Linux VM stack—including Resource Group, Virtual Network, Subnet, Public IP, Network Security Group (with rules), Network Interface, OS Disk, optional Storage Account (boot diagnostics), and optional Managed Data Disks—from a single minimal module block.

All defaults live in [`locals.tf`](locals.tf) and use ternary expressions (`var.<name> != null ? var.<name> : <default>`) so any setting can be overridden by the caller without changing module code.

## Module Structure

| File | Contents |
| --- | --- |
| [`versions.tf`](versions.tf) | Terraform (`>= 1.3.0`) and `azurerm` (`> 5.0.0`) version constraints |
| [`variables.tf`](variables.tf) | Minimal required input + optional `default = null` overrides |
| [`locals.tf`](locals.tf) | All defaults, derived names, and ternary override expressions |
| [`resource_group.tf`](resource_group.tf) | Optional Resource Group |
| [`network.tf`](network.tf) | VNet, Subnet, Public IP, NIC, and NIC–NSG association |
| [`nsg.tf`](nsg.tf) | Network Security Group and dynamic security rules |
| [`storage.tf`](storage.tf) | Optional Storage Account (boot diagnostics / general purpose) |
| [`disks.tf`](disks.tf) | Optional managed data disks and attachments |
| [`main.tf`](main.tf) | Core Linux Virtual Machine resource |
| [`outputs.tf`](outputs.tf) | Module outputs |
| [`AGENTS.md`](AGENTS.md) / [`.github/agents/`](.github/agents/) | Industry-standard Terraform specialist agents |
| [`.github/copilot-instructions.md`](.github/copilot-instructions.md) | Repository-wide instructions and conventions |

## Minimal Usage

Only `name` and an SSH public key (`admin_ssh_public_key`) are required to deploy the full VM stack:

```hcl
provider "azurerm" {
  features {}
}

module "rhel_vm" {
  source = "git::https://github.com/ignxakuma/Terraform_deploy_RHEL.git"

  name                 = "bundle01-dev"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")
}
```

See [`examples/minimal`](examples/minimal) for a runnable example.

### What Gets Created by Default

| Component | Default Value |
| --- | --- |
| Resource Group | `<name>-rg` in `eastus` |
| Virtual Network | `<name>-vnet` (`10.0.0.0/16`) |
| Subnet | `<name>-snet` (`10.0.1.0/24`) |
| Public IP | `<name>-pip` (`Standard`, `Static`) |
| NSG | `<name>-nsg` with inbound SSH (22), HTTP (80), HTTPS (443) and outbound allow-all |
| Network Interface | `<name>-nic` (dynamic private IP + public IP + NSG association) |
| Linux VM | `<name>`, `Standard_B1s`, `adminuser`, RHEL `8-gen2` (`latest`) |
| OS Disk | `<name>-osdisk`, `ReadWrite`, `Premium_LRS` |
| Boot Diagnostics | Enabled using Azure-managed storage |
| Storage Account | Disabled by default (set `create_storage_account = true` to create and attach for boot diagnostics) |
| Data Disks | None (pass `data_disks` map to create and attach extra managed disks) |

> **Security Note:** The default SSH inbound rule allows `*` so minimal setups work immediately. Override `ssh_source_address_prefix` (or `nsg_rules`) to restrict SSH access to trusted IP ranges in production.

## Full Override Example

```hcl
module "rhel_vm" {
  source = "git::https://github.com/ignxakuma/Terraform_deploy_RHEL.git"

  name                 = "app-prod-01"
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")

  # General / Resource Group
  location              = "centralindia"
  create_resource_group = false
  resource_group_name   = "existing-app-rg"
  tags = {
    Env   = "Prod"
    Owner = "Platform"
  }

  # Networking (or pass subnet_id to reuse an existing subnet and skip VNet/subnet creation)
  vnet_address_space        = ["10.20.0.0/16"]
  subnet_address_prefixes   = ["10.20.1.0/24"]
  ssh_source_address_prefix = "203.0.113.10/32"

  # VM & Disks
  vm_size                      = "Standard_D2s_v5"
  zone                         = "1"
  os_disk_size_gb              = 64
  os_disk_storage_account_type = "Premium_LRS"

  data_disks = {
    data01 = {
      disk_size_gb         = 128
      lun                  = 0
      storage_account_type = "StandardSSD_LRS"
      caching              = "ReadWrite"
    }
  }

  # Optional Storage Account for boot diagnostics
  create_storage_account = true
  storage_account_name   = "appprod01bootdiag"

  # Optional Managed Identity
  identity_type = "SystemAssigned"
}
```

## Multiple VMs with `for_each`

Yes—because this module has no `provider`/`backend` blocks and derives resource names from `var.name`, you can call it with `for_each`:

### Isolated Stack per VM (minimal)

```hcl
module "rhel_vms" {
  source   = "git::https://github.com/ignxakuma/Terraform_deploy_RHEL.git"
  for_each = toset(["web-01", "web-02"])

  name                 = each.key
  admin_ssh_public_key = file("~/.ssh/id_rsa.pub")
}
```

### Shared Resource Group, VNet & Subnet (recommended)

Create the shared network once and pass `create_resource_group = false`, `create_vnet = false`, `create_subnet = false`, and `subnet_id`. Setting `create_* = false` explicitly avoids plan-time unknown `count` errors when `subnet_id` comes from a resource created in the same apply.

See [`examples/multiple-vms`](examples/multiple-vms) for a full example with per-VM overrides (`vm_size`, `create_public_ip`, `os_disk_size_gb`, `data_disks`).

## Notes on Legacy Files & `azurerm` 5.x

- Provider constraint is `azurerm > 5.0.0` (uses `accelerated_networking_enabled` and `ip_forwarding_enabled` on `azurerm_network_interface`, replacing the removed 3.x `enable_*` arguments).
- In `azurerm` 5.0+, `resource_provider_registrations` defaults to `none` (and `skip_provider_registration` was removed). Ensure required Azure Resource Providers (`Microsoft.Compute`, `Microsoft.Network`, and `Microsoft.Storage` if creating a storage account) are registered in your subscription, or set `resource_provider_registrations = "legacy"` in your caller `provider "azurerm"` block.
- Backend and `provider "azurerm"` blocks were removed from the root module so it can be consumed directly as a reusable Terraform module.
- The hardcoded SSH key from the original `main.tf` was removed and replaced with `var.admin_ssh_public_key`.
- The default `allow-all-inbound` NSG rule from the original config was removed for safety; pass custom `nsg_rules` if additional inbound ports are needed.
- `Jenkinsfile` still references the previous root variables (`bundle_name`, `env_name`) and should be updated if you continue running Jenkins pipelines against this repo.

## Requirements

| Name | Version |
| --- | --- |
| terraform | `>= 1.3.0` |
| azurerm | `> 5.0.0` |

## Key Inputs

All optional variables default to `null` in [`variables.tf`](variables.tf) and resolve in [`locals.tf`](locals.tf) via ternary operators.

| Name | Required | Default (in `locals.tf`) | Description |
| --- | --- | --- | --- |
| `name` | yes | — | Base name for VM and dependent resources |
| `admin_ssh_public_key` | conditional | `null` | Required when `disable_password_authentication` is `true` |
| `admin_password` | conditional | `null` | Required when `disable_password_authentication` is `false` |
| `admin_username` | no | `"adminuser"` | Admin username |
| `disable_password_authentication` | no | `true` | Disable password login |
| `location` | no | `"eastus"` | Azure region |
| `create_resource_group` | no | `true` | Create or reuse resource group |
| `resource_group_name` | no | `"<name>-rg"` | Resource group name |
| `create_vnet` / `create_subnet` | no | `true` (when `subnet_id == null`) | Create or reuse VNet/subnet |
| `vnet_name` / `subnet_name` | no | `"<name>-vnet"` / `"<name>-snet"` | VNet and subnet names |
| `vnet_address_space` / `subnet_address_prefixes` | no | `["10.0.0.0/16"]` / `["10.0.1.0/24"]` | CIDRs |
| `subnet_id` | no | `null` | Reuse existing subnet (skips VNet/subnet creation) |
| `create_public_ip` / `public_ip_id` | no | `true` / `null` | Create or attach existing public IP |
| `public_ip_allocation_method` / `public_ip_sku` | no | `"Static"` / `"Standard"` | Public IP settings |
| `create_nsg` / `nsg_id` | no | `true` / `null` | Create or attach existing NSG |
| `ssh_source_address_prefix` | no | `"*"` | Source prefix for default SSH rule |
| `nsg_rules` | no | SSH, HTTP, HTTPS inbound + all outbound | Map of NSG rules |
| `nic_name` / `nic_ip_configuration_name` | no | `"<name>-nic"` / `"internal"` | NIC naming |
| `private_ip_address_allocation` / `private_ip_address` | no | `"Dynamic"` / `null` | Private IP config |
| `create_storage_account` | no | `false` | Optionally create storage account for boot diagnostics |
| `storage_account_name` | no | Sanitized `<name>sa` (max 24 chars) | Globally unique storage account name |
| `vm_name` / `computer_name` | no | `var.name` / sanitized `vm_name` | VM & guest hostname |
| `vm_size` | no | `"Standard_B1s"` | Azure VM SKU |
| `source_image_reference` | no | RedHat RHEL `8-gen2` `latest` | Marketplace image |
| `source_image_id` | no | `null` | Custom image ID (overrides `source_image_reference`) |
| `os_disk_name` / `os_disk_caching` / `os_disk_storage_account_type` | no | `"<name>-osdisk"` / `"ReadWrite"` / `"Premium_LRS"` | OS disk settings |
| `os_disk_size_gb` | no | `null` | Optional OS disk size in GB |
| `data_disks` | no | `{}` | Map of additional managed data disks |
| `enable_boot_diagnostics` | no | `true` | Enable VM boot diagnostics |
| `identity_type` / `identity_ids` | no | `null` / `[]` | Managed identity config |
| `tags` | no | `{ Env = "Dev", ManagedBy = "Terraform" }` | Resource tags |

## Outputs

`resource_group_name`, `resource_group_id`, `location`, `vnet_id`, `vnet_name`, `subnet_id`, `nsg_id`, `public_ip_id`, `public_ip_address`, `nic_id`, `private_ip_address`, `storage_account_id`, `storage_account_name`, `storage_account_primary_blob_endpoint`, `vm_id`, `vm_name`, `vm_identity`, `data_disk_ids`.
