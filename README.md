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
| [`nsg.tf`](nsg.tf) | Network Security Group and `for_each`-managed security rules |
| [`storage.tf`](storage.tf) | Optional Storage Account (boot diagnostics / general purpose) |
| [`disks.tf`](disks.tf) | Optional managed data disks and attachments |
| [`main.tf`](main.tf) | Core Linux Virtual Machine resource |
| [`outputs.tf`](outputs.tf) | Module outputs |
| [`examples/`](examples/) | Runnable examples (`minimal`, `multiple-vms`) |
| [`.github/workflows/terraform_build.yaml`](.github/workflows/terraform_build.yaml) | GitHub Actions workflow (`terraform init -input=false`) |
| [`Jenkinsfile`](Jenkinsfile) | Legacy Jenkins pipeline (passes removed `bundle_name`/`env_name`) |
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
| NSG | `<name>-nsg` with inbound SSH (22), HTTP (80), HTTPS (443) and outbound allow-all (priority `4096`) |
| Network Interface | `<name>-nic` (dynamic private IP + public IP + NSG association) |
| Linux VM | `<name>`, `Standard_B1s`, `adminuser`, RHEL `8-gen2` (`latest`) |
| OS Disk | `<name>-osdisk`, `ReadWrite`, `Premium_LRS` |
| Boot Diagnostics | Enabled using Azure-managed storage |
| Storage Account | Disabled by default (set `create_storage_account = true` to create and attach for boot diagnostics) |
| Data Disks | None (pass `data_disks` map to create and attach extra managed disks) |

> **Security Note:** Default inbound rules allow `*` on SSH (22), HTTP (80), and HTTPS (443) with `create_public_ip = true` so minimal setups work immediately. For production, set `create_public_ip = false` (private VMs) or restrict `ssh_source_address_prefix` / replace `nsg_rules` completely (supplying `nsg_rules` **replaces** all default inbound and outbound rules).

## Override Example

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

  # Networking (for a same-apply subnet_id, also set create_vnet = false and create_subnet = false)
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

Create the shared network once and pass `create_resource_group = false`, `create_vnet = false`, `create_subnet = false`, and `subnet_id`. If also passing a same-apply `nsg_id`, set `create_nsg = false` and `associate_nsg = true`. Explicit booleans prevent plan-time unknown `count` errors when referencing resources created in the same apply.

See [`examples/multiple-vms`](examples/multiple-vms) for a full example with per-VM overrides (`vm_size`, `create_public_ip`, `os_disk_size_gb`, `data_disks`).

## Notes on Legacy Files & `azurerm` 5.x

- Provider constraint is `azurerm > 5.0.0` (uses `accelerated_networking_enabled` and `ip_forwarding_enabled` on `azurerm_network_interface`, replacing the deprecated `enable_*` arguments removed in `azurerm` 4.0+).
- In `azurerm` 5.0+, `resource_provider_registrations` defaults to `none` (and `skip_provider_registration` was removed). Ensure required Azure Resource Providers (`Microsoft.Compute`, `Microsoft.Network`, and `Microsoft.Storage` if creating a storage account) are registered in your subscription, or set `resource_provider_registrations = "legacy"` in your caller `provider "azurerm"` block.
- Backend and `provider "azurerm"` blocks were removed from the root module so it can be consumed directly as a reusable Terraform module.
- The hardcoded SSH key from the original `main.tf` was removed and replaced with `var.admin_ssh_public_key`.
- The default `allow-all-inbound` NSG rule from the original config was removed for safety; pass custom `nsg_rules` (which **replaces** all default inbound and outbound rules) to customize the rule set.
- `Jenkinsfile` still passes the removed `bundle_name`/`env_name` variables, omits the required `name` and `admin_ssh_public_key` inputs, and hardcodes `branch: 'master'`. Update it if you continue running Jenkins pipelines against this repo.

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
| `admin_ssh_public_key` | conditional | `null` | Required (non-empty) when `disable_password_authentication` is `true` |
| `admin_password` | conditional | `null` | Required (non-empty, sensitive) when `disable_password_authentication` is `false` |
| `admin_username` | no | `"adminuser"` | Admin username |
| `disable_password_authentication` | no | `true` | Disable password login |
| `location` | no | `"eastus"` | Azure region |
| `create_resource_group` | no | `true` | Create or reuse resource group |
| `resource_group_name` | no | `"<name>-rg"` | Resource group name (required when `create_resource_group = false`) |
| `create_vnet` / `create_subnet` | no | `true` (when `subnet_id == null`) | Create or reuse VNet/subnet (set `false` explicitly for same-apply `subnet_id`) |
| `vnet_name` / `subnet_name` | no | `"<name>-vnet"` / `"<name>-snet"` | VNet and subnet names |
| `vnet_address_space` / `subnet_address_prefixes` | no | `["10.0.0.0/16"]` / `["10.0.1.0/24"]` | CIDRs |
| `subnet_id` | no | `null` | Reuse existing subnet (skips VNet/subnet creation by default) |
| `create_public_ip` / `public_ip_id` | no | `true` (when `public_ip_id == null`) / `null` | Create or attach existing public IP |
| `public_ip_name` | no | `"<name>-pip"` | Public IP resource name |
| `public_ip_allocation_method` / `public_ip_sku` | no | `"Static"` / `"Standard"` | Public IP settings (`Standard` or `StandardV2`) |
| `create_nsg` / `nsg_id` | no | `true` (when `nsg_id == null`) / `null` | Create or attach existing NSG |
| `nsg_name` | no | `"<name>-nsg"` | Network security group name |
| `associate_nsg` | no | `true` (when `create_nsg` or `nsg_id != null`) | Associate NSG with NIC (set `true` explicitly for same-apply `nsg_id`) |
| `ssh_source_address_prefix` | no | `"*"` | Source prefix for default SSH rule |
| `nsg_rules` | no | SSH, HTTP, HTTPS inbound + all outbound (`4096`) | Map of NSG rules (**replaces** all default rules) |
| `nic_name` / `nic_ip_configuration_name` | no | `"<name>-nic"` / `"internal"` | NIC naming |
| `private_ip_address_allocation` / `private_ip_address` | no | `"Dynamic"` / `null` | Private IP config (`private_ip_address` used only when `Static`) |
| `accelerated_networking_enabled` | no | `false` | Enable accelerated networking on the NIC |
| `ip_forwarding_enabled` | no | `false` | Enable IP forwarding on the NIC |
| `create_storage_account` | no | `false` | Optionally create storage account for boot diagnostics |
| `storage_account_name` | no | Sanitized `<name>sa` (max 24 chars) | Globally unique storage account name (`3-24` lowercase alphanumeric) |
| `storage_account_tier` / `storage_account_replication_type` / `storage_account_kind` | no | `"Standard"` / `"LRS"` / `"StorageV2"` | Storage account settings |
| `vm_name` / `computer_name` | no | `var.name` / sanitized `vm_name` | VM & guest hostname (trimmed of edge hyphens) |
| `vm_size` | no | `"Standard_B1s"` | Azure VM SKU |
| `zone` | no | `null` | Availability zone for VM, `Standard`/`StandardV2` PIP, and data disks |
| `custom_data` | no | `null` | Base64 cloud-init / custom data (sensitive) |
| `provision_vm_agent` | no | `true` | Provision the Azure Linux VM Agent |
| `source_image_reference` | no | RedHat RHEL `8-gen2` `latest` | Marketplace image |
| `source_image_id` | no | `null` | Custom image ID (overrides `source_image_reference`) |
| `os_disk_name` / `os_disk_caching` / `os_disk_storage_account_type` | no | `"<vm_name>-osdisk"` / `"ReadWrite"` / `"Premium_LRS"` | OS disk settings |
| `os_disk_size_gb` | no | `null` | Optional OS disk size in GB |
| `os_disk_write_accelerator_enabled` | no | `false` | Enable write accelerator on the OS disk |
| `data_disks` | no | `{}` | Extra managed disks (nested defaults: `StandardSSD_LRS`, `Empty`, `ReadWrite`, `zone = local.zone`) |
| `enable_boot_diagnostics` | no | `true` | Enable VM boot diagnostics |
| `boot_diagnostics_storage_account_uri` | no | `null` (or created storage endpoint) | Existing storage blob URI for boot diagnostics |
| `identity_type` / `identity_ids` | no | `null` / `[]` | Managed identity config (`identity_ids` required when `UserAssigned`) |
| `tags` | no | `{ Env = "Dev", ManagedBy = "Terraform" }` | Resource tags (replaces defaults when provided) |

## Outputs

`resource_group_name`, `resource_group_id`, `location`, `vnet_id`, `vnet_name`, `subnet_id`, `nsg_id`, `public_ip_id`, `public_ip_address`, `nic_id`, `private_ip_address`, `storage_account_id`, `storage_account_name`, `storage_account_primary_blob_endpoint`, `vm_id`, `vm_name`, `vm_identity`, `data_disk_ids`.
