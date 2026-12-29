# AGENTS.md — Terraform Module Agents

This file defines repository rules and specialist agents for `terraform-module-rhel-vm` (`azurerm > 5.0.0`, Terraform `>= 1.3.0`).

See [`.github/copilot-instructions.md`](.github/copilot-instructions.md) for the complete **Terraform Module Standard**.

## Quick Rules for All Agents

- **Layout:** `providers.tf`, `data.tf`, `moved.tf`, `variables.tf`, `locals.tf`, `output.tf`, `_<resource>.tf`, `README.md`. **Never** add `main.tf` or `outputs.tf`.
- **Naming:** Uppercase globals (`APP_NAME`, `ENVIRONMENT`, `LOCATION`, `BUSINESS`, `SPOKE_TYPE`, `HARDENING_ENABLED`, `DATADOG_SUPERVISION_TAGS`); `snake_case` object inputs; `lower_snake_case` outputs; `${environment}-${name}` map keys.
- **Tags & Lifecycle:** Merge `main_tags`, `controlTower_tags`, `datadog_tags`; ignore Control Tower tag drift (`availability`, `integrity`, `confidentiality`, `traceability`, `spoke_type`). Bump `terraform_module_version` on changes.
- **Security:** Private networking by default, `SystemAssigned` identity by default, TLS 1.2 & `DenyAll` disk access, zero hardcoded secrets.
- **Commits:** Conventional Commits (`type(scope): subject`, `!` + `BREAKING CHANGE:` when breaking).

## Specialist Agents

| Agent | File | Focus |
| --- | --- | --- |
| **Terraform Architect** | [`.github/agents/terraform-architect.agent.md`](.github/agents/terraform-architect.agent.md) | Standard layout (no `main.tf`/`outputs.tf`), `object`/`optional(...)` inputs, canonical `locals.tf`, `for_each` `${environment}-${name}` keys, `moved.tf`, cross-module compatibility. |
| **Terraform Security Reviewer** | [`.github/agents/terraform-security-reviewer.agent.md`](.github/agents/terraform-security-reviewer.agent.md) | Private-by-default networking, NSG/SSH, TLS 1.2/storage/disk hardening, `SystemAssigned` identity, Control Tower tags, secrets hygiene. |
| **Terraform Validator & Tester** | [`.github/agents/terraform-validator.agent.md`](.github/agents/terraform-validator.agent.md) | Syntax, `terraform fmt/validate`, `azurerm > 5.0.0` attributes, reference integrity, type unification, and `examples/*`. |
| **Terraform Docs Reviewer** | [`.github/agents/terraform-docs-reviewer.agent.md`](.github/agents/terraform-docs-reviewer.agent.md) | Short 1–2 screen `README.md` with exact section order (`Purpose`, `Inputs`, `Outputs`, `Example`, `Notes`) synced with `variables.tf`/`output.tf`. |

## Standard PR Testing Workflow

1. Run **Terraform Validator & Tester**
2. Run **Terraform Security Reviewer**
3. Run **Terraform Architect**
4. Run **Terraform Docs Reviewer**
5. Clearly state whether `terraform` CLI checks ran or static checks were used.
