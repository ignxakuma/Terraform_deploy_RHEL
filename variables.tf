# ------------------------------------------------------------------------------
# Global Standard Inputs
# ------------------------------------------------------------------------------

variable "APP_NAME" {
  description = "Application name used to derive lowercased resource names and main_tags.app_name."
  type        = string

  validation {
    condition     = length(trimspace(var.APP_NAME)) > 0
    error_message = "APP_NAME must not be empty."
  }
}

variable "ENVIRONMENT" {
  description = "Target deployment environment (for example: dev, uat, prod). Used in naming, map keys, and main_tags."
  type        = string

  validation {
    condition     = length(trimspace(var.ENVIRONMENT)) > 0
    error_message = "ENVIRONMENT must not be empty."
  }
}

variable "LOCATION" {
  description = "Default Azure region for resources when not overridden on the virtual_machine object."
  type        = string
  default     = "eastus"
}

variable "BUSINESS" {
  description = "Optional business unit identifier included in tags when provided."
  type        = string
  default     = null
}

variable "SPOKE_TYPE" {
  description = "Optional spoke classification (for example: private, public, dmz). Controls controlTower_tags.spoke_type and default public_network_access_enabled."
  type        = string
  default     = null
}

variable "HARDENING_ENABLED" {
  description = "Whether hardened private-by-default security settings (such as public_network_access_enabled = false) are enforced."
  type        = bool
  default     = true
}

variable "DATADOG_SUPERVISION_TAGS" {
  description = "Datadog supervision tags merged into all taggable resources."
  type        = map(string)
  default     = {}
}

# ------------------------------------------------------------------------------
# Cross-Module Ecosystem Inputs
# ------------------------------------------------------------------------------

variable "resource_group" {
  description = "Map of existing resource groups keyed by resource_group_key (default key: Backend)."
  type = map(object({
    id       = optional(string)
    name     = optional(string)
    location = optional(string)
  }))
  default = {}
}

variable "virtual_network" {
  description = "Map of existing virtual networks keyed by virtual_network_key (default key: <environment>-vnet), including optional subnet and private_dns_zone maps."
  type = map(object({
    id                  = optional(string)
    name                = optional(string)
    resource_group_name = optional(string)
    subnet = optional(map(object({
      id   = optional(string)
      name = optional(string)
    })), {})
    private_dns_zone = optional(map(object({
      id   = optional(string)
      name = optional(string)
    })), {})
  }))
  default = {}
}

variable "log_analytics_workspace" {
  description = "Map of Log Analytics workspaces keyed by log_analytics_workspace_key for diagnostic settings."
  type = map(object({
    id           = optional(string)
    name         = optional(string)
    workspace_id = optional(string)
  }))
  default = {}
}

variable "monitoring" {
  description = "Optional monitoring and diagnostics configuration passed to shared diagnostic settings."
  type = object({
    enabled                     = optional(bool)
    log_analytics_workspace_key = optional(string)
    log_analytics_workspace_id  = optional(string)
    retention_in_days           = optional(number)
  })
  default = null
}

# ------------------------------------------------------------------------------
# Tagging Inputs
# ------------------------------------------------------------------------------

variable "controlTower_tags" {
  description = "Optional override map for Control Tower governance tags (availability, integrity, confidentiality, traceability, spoke_type)."
  type        = map(string)
  default     = null
}

variable "tags" {
  description = "Optional additional tags merged after main_tags, controlTower_tags, and datadog_tags."
  type        = map(string)
  default     = {}
}

# ------------------------------------------------------------------------------
# Authentication & Sensitive Inputs (kept outside virtual_machine object to avoid masking non-secret plans)
# ------------------------------------------------------------------------------

variable "admin_ssh_public_key" {
  description = "SSH public key content for Linux VM admin login. Required when disable_password_authentication is true (default)."
  type        = string
  default     = null
}

variable "admin_password" {
  description = "Admin password for Linux VM login. Required (sensitive) when disable_password_authentication is false."
  type        = string
  default     = null
  sensitive   = true
}

variable "custom_data" {
  description = "Base64-encoded cloud-init or custom script data passed to the VM on launch. Avoid storing long-lived secrets here."
  type        = string
  default     = null
  sensitive   = true
}

# ------------------------------------------------------------------------------
# Resource-Specific Inputs
# ------------------------------------------------------------------------------

variable "virtual_machine" {
  description = "Configuration object for the Linux (RHEL) virtual machine and its dependent networking, NSG, OS disk, and identity settings."
  type = object({
    name                            = optional(string)
    computer_name                   = optional(string)
    environment                     = optional(string)
    location                        = optional(string)
    size                            = optional(string)
    zone                            = optional(string)
    admin_username                  = optional(string)
    disable_password_authentication = optional(bool)
    provision_vm_agent              = optional(bool)
    enable_boot_diagnostics         = optional(bool)
    boot_diagnostics_storage_uri    = optional(string)
    source_image_id                 = optional(string)
    source_image_reference = optional(object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    }))
    os_disk = optional(object({
      name                      = optional(string)
      caching                   = optional(string)
      storage_account_type      = optional(string)
      disk_size_gb              = optional(number)
      write_accelerator_enabled = optional(bool)
    }))
    identity = optional(object({
      type         = optional(string)
      identity_ids = optional(list(string))
    }))
    resource_group_key            = optional(string)
    create_resource_group         = optional(bool)
    resource_group_name           = optional(string)
    virtual_network_key           = optional(string)
    subnet_key                    = optional(string)
    create_vnet                   = optional(bool)
    vnet_name                     = optional(string)
    vnet_address_space            = optional(list(string))
    create_subnet                 = optional(bool)
    subnet_name                   = optional(string)
    subnet_address_prefixes       = optional(list(string))
    subnet_id                     = optional(string)
    create_public_ip              = optional(bool)
    public_ip_name                = optional(string)
    public_ip_allocation_method   = optional(string)
    public_ip_sku                 = optional(string)
    public_ip_id                  = optional(string)
    create_nsg                    = optional(bool)
    nsg_name                      = optional(string)
    nsg_id                        = optional(string)
    associate_nsg                 = optional(bool)
    ssh_source_address_prefix     = optional(string)
    nsg_rules = optional(map(object({
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_port_range            = optional(string)
      source_port_ranges           = optional(list(string))
      destination_port_range       = optional(string)
      destination_port_ranges      = optional(list(string))
      source_address_prefix        = optional(string)
      source_address_prefixes      = optional(list(string))
      destination_address_prefix   = optional(string)
      destination_address_prefixes = optional(list(string))
      description                  = optional(string)
    })))
    nic_name                       = optional(string)
    nic_ip_configuration_name      = optional(string)
    private_ip_address_allocation  = optional(string)
    private_ip_address             = optional(string)
    accelerated_networking_enabled = optional(bool)
    ip_forwarding_enabled          = optional(bool)
    log_analytics_workspace_key    = optional(string)
    controlTower_tags              = optional(map(string))
    tags                           = optional(map(string))
  })
  default = {}

  validation {
    condition     = try(var.virtual_machine.public_ip_sku, null) == null || contains(["Standard", "StandardV2"], try(var.virtual_machine.public_ip_sku, "Standard"))
    error_message = "virtual_machine.public_ip_sku must be \"Standard\" or \"StandardV2\"."
  }
}

variable "storage_account" {
  description = "Optional storage account configuration (used for boot diagnostics or general purpose). Defaults to disabled so Azure-managed boot diagnostics is used."
  type = object({
    enabled                       = optional(bool)
    name                          = optional(string)
    account_tier                  = optional(string)
    account_replication_type      = optional(string)
    account_kind                  = optional(string)
    public_network_access_enabled = optional(bool)
    shared_access_key_enabled     = optional(bool)
    private_endpoint_enabled      = optional(bool)
  })
  default = null

  validation {
    condition     = var.storage_account == null || try(var.storage_account.name, null) == null || can(regex("^[a-z0-9]{3,24}$", var.storage_account.name))
    error_message = "storage_account.name must be 3-24 lowercase alphanumeric characters."
  }
}

variable "data_disks" {
  description = "Map of additional managed data disks to create and attach to the VM. Keys are prefixed with '<environment>-' in resource state. Nested defaults: storage_account_type = \"StandardSSD_LRS\", create_option = \"Empty\", caching = \"ReadWrite\", public_network_access_enabled = false, network_access_policy = \"DenyAll\"."
  type = map(object({
    disk_size_gb                  = number
    lun                           = number
    storage_account_type          = optional(string)
    create_option                 = optional(string)
    caching                       = optional(string)
    zone                          = optional(string)
    public_network_access_enabled = optional(bool)
    network_access_policy         = optional(string)
  }))
  default = {}
}
