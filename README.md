# terraform-module-rhel-vm

## Purpose

Provisions a hardened Azure Linux (RHEL) Virtual Machine with its dependent networking, NSG, OS disk, system-assigned managed identity, and optional storage account and managed data disks using `azurerm > 5.0.0`. Use it standalone for a quick private VM stack or inside an ecosystem package via the standard `resource_group`, `virtual_network`, `log_analytics_workspace`, and `monitoring` maps.

## Inputs

| name | type | default | description | required |
| --- | --- | --- | --- | --- |
| `APP_NAME` | `string` | — | Application name for lowercased naming and `main_tags.app_name` | yes |
| `ENVIRONMENT` | `string` | — | Environment (`dev`, `uat`, `prod`) used in naming, keys, and `main_tags` | yes |
| `LOCATION` | `string` | `"eastus"` | Default Azure region | no |
| `BUSINESS` | `string` | `null` | Optional business unit tag | no |
| `SPOKE_TYPE` | `string` | `null` | Spoke type (`private`, `public`, `dmz`); drives `controlTower_tags.spoke_type` and storage public access | no |
| `HARDENING_ENABLED` | `bool` | `true` | Enforce hardened private-by-default defaults | no |
| `DATADOG_SUPERVISION_TAGS` | `map(string)` | `{}` | Datadog supervision tags merged into all resources | no |
| `resource_group` | `map(object)` | `{}` | Existing resource groups keyed by `resource_group_key` (default `Backend`) | no |
| `virtual_network` | `map(object)` | `{}` | Existing VNets (`subnet`, `private_dns_zone`) keyed by `virtual_network_key` (default `<environment>-vnet`) | no |
| `log_analytics_workspace` | `map(object)` | `{}` | Log Analytics workspaces keyed by `log_analytics_workspace_key` | no |
| `monitoring` | `object` | `null` | Diagnostics config (`enabled`, `log_analytics_workspace_key`, `log_analytics_workspace_id`, `retention_in_days`) | no |
| `controlTower_tags` | `map(string)` | `null` | Override Control Tower tags (`availability`, `integrity`, `confidentiality`, `traceability`, `spoke_type`) | no |
| `tags` | `map(string)` | `{}` | Extra tags merged after `main_tags`, `controlTower_tags`, and `datadog_tags` | no |
| `admin_ssh_public_key` | `string` | `null` | SSH public key (required when `disable_password_authentication` is `true`) | conditional |
| `admin_password` | `string` | `null` | Sensitive admin password (required when `disable_password_authentication` is `false`) | conditional |
| `custom_data` | `string` | `null` | Sensitive base64 cloud-init / custom data | no |
| `virtual_machine` | `object` | `{}` | VM, networking, NSG, OS disk, identity, and lookup key overrides (see [`variables.tf`](variables.tf)) | no |
| `storage_account` | `object` | `null` | Optional storage account config (`enabled`, `name`, SKU, public access, shared key, private endpoint) | no |
| `data_disks` | `map(object)` | `{}` | Extra managed data disks (`disk_size_gb`, `lun`, tier, caching, network access policy) | no |

## Outputs

| name | description |
| --- | --- |
| `id` | Resource ID of the primary Linux virtual machine |
| `name` | Name of the primary Linux virtual machine |
| `location` | Azure region where the VM is deployed |
| `virtual_machine` | Map keyed by `<environment>-<name>` with `id`, `name`, `location`, `private_ip_address`, `public_ip_address`, `identity` |
| `resource_group_id` / `resource_group_name` | Created or looked-up resource group ID and name |
| `virtual_network_id` / `virtual_network_name` | Created or looked-up VNet ID and name (`null` if reusing a subnet without `vnet_name`) |
| `subnet_id` | Subnet ID attached to the VM NIC |
| `network_security_group_id` | Associated NSG ID (`null` if none) |
| `network_interface_id` | VM network interface ID |
| `private_ip_address` | Assigned private IP address |
| `public_ip_id` / `public_ip_address` | Public IP ID and address (`null` when disabled) |
| `storage_account_id` / `storage_account_name` / `storage_account_primary_blob_endpoint` | Optional storage account details (`null` when disabled) |
| `data_disks` | Map keyed by `<environment>-<disk_key>` with `id`, `name`, `lun` |
| `private_endpoint_config` | Canonical map ready for `terraform-module-privateEndpoint` |
| `diagnostic_setting_config` | Canonical object ready for `terraform-module-diagnosticSetting` |
| `tags` | Final merged tag map |

## Example

```hcl
module "rhel_vm" {
  source = "git::https://github.com/ignxakuma/Terraform_deploy_RHEL.git"

  APP_NAME             = "myapp"
  ENVIRONMENT          = "dev"
  LOCATION             = "eastus"
  admin_ssh_public_key = file("~/.ssh/id_ed25519.pub")
}
```

See [`examples/minimal`](examples/minimal) and [`examples/multiple-vms`](examples/multiple-vms) (using `for_each` with shared `resource_group` and `virtual_network` maps).

## Notes

- **Private networking & hardening:** Public IP defaults to disabled (`create_public_ip = false`), default SSH ingress is restricted to `VirtualNetwork`, outbound allow-all uses priority `4096`, managed data disks default to `public_network_access_enabled = false` / `network_access_policy = "DenyAll"`, and the VM defaults to `SystemAssigned` managed identity. Optional storage enforces TLS 1.2, HTTPS-only, `allow_nested_items_to_be_public = false`, `shared_access_key_enabled = false`, and `public_network_access_enabled = false` (unless `HARDENING_ENABLED = false` and `SPOKE_TYPE = "public"`).
- **Private endpoints & diagnostics:** Supply `virtual_network` (`<environment>-private-endpoint-subnet` / `-routed` and `privatelink.blob.core.windows.net`), `log_analytics_workspace`, and `monitoring` inputs to generate `private_endpoint_config` and `diagnostic_setting_config` outputs for the shared `terraform-module-privateEndpoint` and `terraform-module-diagnosticSetting` modules.
- **Control Tower tags:** All taggable resources ignore changes to `availability`, `integrity`, `confidentiality`, `traceability`, and `spoke_type`.
- **`azurerm > 5.0.0`:** `resource_provider_registrations` defaults to `none` in callers' `provider "azurerm"` blocks; ensure `Microsoft.Compute`, `Microsoft.Network`, and `Microsoft.Storage` are registered or set `resource_provider_registrations = "legacy"`.
- **Legacy files:** `Jenkinsfile` is untouched and still targets removed `bundle_name`/`env_name` variables. `terraform_module_version` is `2.0.0`.
