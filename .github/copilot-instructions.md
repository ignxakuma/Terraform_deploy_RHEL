# Repository Instructions — Terraform Module Standard

This repository implements `terraform-module-rhel-vm` (`azurerm > 5.0.0`, Terraform `>= 1.3.0`) following the ecosystem **Terraform Module Standard**.

## Repository Layout

| File / Directory | Purpose |
| --- | --- |
| `providers.tf` | Terraform and `hashicorp/azurerm` (`> 5.0.0`) requirements (never add `backend` or default `provider` blocks). |
| `data.tf` | Shared data sources (`azurerm_client_config`). |
| `moved.tf` | Static `moved` blocks for state migrations. |
| `variables.tf` | Uppercase global inputs, cross-module maps, sensitive auth inputs, and `object`/`optional(...)` resource inputs. |
| `locals.tf` | Canonical `local.virtual_machine`, `local.storage_account`, `local.data_disks`, `local.private_endpoint`, `local.diagnostic_setting`, and standard tag merges (`main_tags`, `controlTower_tags`, `datadog_tags`). |
| `_resource_group.tf` | Optional `azurerm_resource_group.this` (`for_each`). |
| `_network.tf` | VNet, Subnet, Public IP (disabled by default), NIC, and NIC–NSG association (`for_each`). |
| `_nsg.tf` | NSG and `for_each`-managed security rules. |
| `_storage_account.tf` | Optional hardened Storage Account (TLS 1.2, HTTPS-only, no public nested items, private default). |
| `_managed_disk.tf` | Optional managed data disks (`DenyAll` default) and attachments. |
| `_virtual_machine.tf` | Core `azurerm_linux_virtual_machine.this` (`for_each`, default `SystemAssigned` identity). |
| `output.tf` | Lower_snake_case outputs (`id`, `name`, `location`, collections keyed by `${environment}-${name}`). |
| `README.md` | Concise 1–2 screen docs (`Purpose`, `Inputs`, `Outputs`, `Example`, `Notes`). |
| `examples/` | Caller examples (`minimal`, `multiple-vms`). |
| `AGENTS.md` | Agent catalog and PR review workflow. |
| `.github/agents/` | Specialist Terraform review agents. |
| `.github/workflows/terraform_build.yaml` | GitHub Actions workflow (`terraform init -input=false`). |
| `Jenkinsfile` | Legacy root Jenkins pipeline (not updated for v2 standard inputs). |

> **Forbidden files:** Never introduce `main.tf` or `outputs.tf`. Use `_<resource>.tf` and `output.tf`.

## Core Conventions

- **Naming:** Global inputs uppercase (`APP_NAME`, `ENVIRONMENT`, `LOCATION`, `BUSINESS`, `SPOKE_TYPE`, `HARDENING_ENABLED`, `DATADOG_SUPERVISION_TAGS`); resource inputs `snake_case` objects; outputs `lower_snake_case`; resource names lowercased `${APP_NAME}-${ENVIRONMENT}-...`; collection keys `${environment}-${name}`.
- **Cross-module maps:** `resource_group` (default key `Backend`), `virtual_network` (default key `${environment}-vnet`, PE subnet keys `${environment}-private-endpoint-subnet` and `-routed`), `log_analytics_workspace`, `monitoring`.
- **Tags & lifecycle:** Merge `local.main_tags`, `local.controlTower_tags`, `local.datadog_tags`, and overrides; bump `terraform_module_version` on interface/behavior changes; include `lifecycle.ignore_changes` for `availability`, `integrity`, `confidentiality`, `traceability`, and `spoke_type` on all taggable resources.
- **Security & networking:** Private-by-default (`create_public_ip = false`, SSH restricted to `VirtualNetwork`, data disks `DenyAll`, storage TLS 1.2 & `public_network_access_enabled` driven by `HARDENING_ENABLED`/`SPOKE_TYPE`), default `SystemAssigned` identity, zero hardcoded secrets.
- **Shared modules:** Export `private_endpoint_config` and `diagnostic_setting_config` for `terraform-module-privateEndpoint` and `terraform-module-diagnosticSetting`.
- **Commits:** Use Conventional Commits (`type(scope): subject`, imperative, no trailing period; `!` + `BREAKING CHANGE:` for breaking changes).
