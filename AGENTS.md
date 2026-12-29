# AGENTS.md — Terraform Module Agents

This file defines the repository guidelines and industry-standard specialist agents for maintaining, reviewing, and testing this Azure Linux (RHEL) Virtual Machine Terraform module (`azurerm > 5.0.0`).

See [`.github/copilot-instructions.md`](.github/copilot-instructions.md) for detailed coding conventions and repository structure.

## Quick Rules for All Agents

- **Provider target:** `hashicorp/azurerm` `> 5.0.0`, Terraform `>= 1.3.0`.
- **Module purity:** Never add `backend` or `provider` blocks to the root module.
- **Override pattern:** Optional inputs default to `null` in `variables.tf` and resolve via ternary operators in `locals.tf`.
- **Separation of concerns:** Keep resources in `resource_group.tf`, `network.tf`, `nsg.tf`, `storage.tf`, `disks.tf`, and `main.tf`.
- **Multi-VM support:** Ensure changes remain safe when consumed via `for_each` (both isolated per-VM stacks and shared RG/VNet/Subnet).
- **Zero secrets:** Never commit credentials, private keys, or hardcoded personal SSH keys.

## Specialist Agents

Individual agent definitions live in [`.github/agents/`](.github/agents/):

| Agent | File | Focus |
| --- | --- | --- |
| **Terraform Architect** | [`.github/agents/terraform-architect.agent.md`](.github/agents/terraform-architect.agent.md) | Module design, file boundaries, `locals.tf` ternary override consistency, `for_each` compatibility, create-vs-reuse resource patterns, and lifecycle preconditions. |
| **Terraform Security Reviewer** | [`.github/agents/terraform-security-reviewer.agent.md`](.github/agents/terraform-security-reviewer.agent.md) | Security & compliance audit (NSG ingress rules, SSH exposure, storage account hardening, disk/OS security, IAM least privilege, secret hygiene, `azurerm` 5.x secure defaults). |
| **Terraform Validator & Tester** | [`.github/agents/terraform-validator.agent.md`](.github/agents/terraform-validator.agent.md) | Syntax, formatting (`terraform fmt`), schema checks (`terraform validate`), static linting (`tflint`), `azurerm > 5.0.0` attribute audit, reference integrity, and `examples/*` compatibility. |
| **Terraform Docs Reviewer** | [`.github/agents/terraform-docs-reviewer.agent.md`](.github/agents/terraform-docs-reviewer.agent.md) | Verifies `README.md`, variable/output descriptions, example usage blocks, and PR summaries match the actual module interface. |

## Standard PR Testing Workflow

On every pull request touching `*.tf` or `examples/**`:

1. Run **Terraform Validator & Tester** to verify formatting, syntax, schema, `azurerm > 5.0.0` compatibility, and examples.
2. Run **Terraform Security Reviewer** to check for misconfigurations, overly permissive rules, and secret leaks.
3. Run **Terraform Architect** to confirm minimal interface design, ternary `locals.tf` overrides, domain file separation, and `for_each` safety.
4. Run **Terraform Docs Reviewer** to verify `README.md`, descriptions, and examples remain accurate.
5. Note clearly in the PR summary whether full `terraform init/validate` ran or static checks were used (when Terraform CLI is unavailable).
