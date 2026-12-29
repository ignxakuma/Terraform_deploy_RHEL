# Repository Instructions — Azure Linux (RHEL) VM Terraform Module

This repository is a reusable Terraform module for provisioning an Azure Linux (RHEL) Virtual Machine and its dependent resources using `azurerm > 5.0.0`.

## Repository Layout

| File / Directory | Responsibility |
| --- | --- |
| `versions.tf` | Terraform (`>= 1.3.0`) and `azurerm` (`> 5.0.0`) version constraints only — never add `backend` or `provider` blocks here. |
| `variables.tf` | Minimal required input (`name`, plus conditionally required `admin_ssh_public_key` or `admin_password`) and optional `default = null` override variables. |
| `locals.tf` | Single source of truth for all defaults, derived names, and ternary override expressions (`var.<x> != null ? var.<x> : <default>`). |
| `resource_group.tf` | Optional `azurerm_resource_group.this`. |
| `network.tf` | `azurerm_virtual_network.this`, `azurerm_subnet.this`, `azurerm_public_ip.this`, `azurerm_network_interface.this`, and NIC↔NSG association. |
| `nsg.tf` | `azurerm_network_security_group.this` and `for_each`-managed `azurerm_network_security_rule.this` rules. |
| `storage.tf` | Optional `azurerm_storage_account.this` (wired to boot diagnostics when enabled). |
| `disks.tf` | Optional `azurerm_managed_disk.data` and `azurerm_virtual_machine_data_disk_attachment.data`. |
| `main.tf` | Core `azurerm_linux_virtual_machine.this` resource. |
| `outputs.tf` | Module outputs for VM, networking, storage, and disks. |
| `examples/` | Runnable caller examples (`minimal`, `multiple-vms`). |
| `README.md` | Module documentation, usage examples, and input/output reference. |
| `AGENTS.md` | Agent catalog and workflow expectations for this repository. |
| `.github/copilot-instructions.md` | Repository-wide instructions and conventions. |
| `.github/agents/` | Role-specific Terraform agent definitions. |
| `.github/workflows/terraform_build.yaml` | GitHub Actions workflow running `terraform init -input=false`. |
| `Jenkinsfile` | Legacy root-level Jenkins pipeline (not updated for new module variables). |

## Core Conventions

1. **Minimal caller interface:** Keep required variables to the bare minimum so a single module block can provision a working VM stack.
2. **Ternary overrides in `locals.tf`:** Optional variables must default to `null` in `variables.tf` and resolve in `locals.tf` via `var.<name> != null ? var.<name> : <default>`.
3. **File separation:** Place each resource domain in its dedicated `.tf` file (`resource_group.tf`, `network.tf`, `nsg.tf`, `storage.tf`, `disks.tf`, `main.tf`). Do not consolidate everything back into `main.tf`.
4. **`for_each` & multi-VM safety:**
   - Never hardcode globally or subscription-unique names; derive defaults from `var.name`.
   - Never reference resource IDs inside `count` expressions (causes plan-time unknown errors on first apply in `for_each` callers).
   - Keep `create_*` flags explicit in shared-network examples (`examples/multiple-vms`).
5. **`azurerm > 5.0.0` compatibility:**
   - Use `accelerated_networking_enabled` and `ip_forwarding_enabled` (not removed `enable_*` attributes).
   - Default Public IP SKU to `Standard` with `Static` allocation (`Basic` is retired for new resources).
   - Document `resource_provider_registrations` defaults (`none` in 5.0+) for caller `provider "azurerm"` blocks.
6. **Security baseline:**
   - Never commit secrets, passwords, private keys, or hardcoded personal SSH public keys.
   - Do not add `allow-all-inbound` NSG rules to defaults.
   - Prefer Azure-managed boot diagnostics (`storage_account_uri = null`) unless a storage account is explicitly requested.
   - Document SSH CIDR restriction (`ssh_source_address_prefix`) for production deployments.
7. **Validation & Documentation:**
   - Run `terraform fmt -recursive`, `terraform init -backend=false`, and `terraform validate` on root and all `examples/*` whenever Terraform is available.
   - Keep `README.md`, variable/output descriptions, and examples synchronized with any interface change.
   - Do not edit legacy `Jenkinsfile` unless explicitly requested.
