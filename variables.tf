# ------------------------------------------------------------------------------
# Required Input
# ------------------------------------------------------------------------------

variable "name" {
  description = "Base name used for the virtual machine and default names of all dependent resources (RG, VNet, subnet, NIC, NSG, Public IP, OS disk, etc.)."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "The name variable must not be empty."
  }
}

# ------------------------------------------------------------------------------
# Authentication (Provide admin_ssh_public_key for default SSH-only login)
# ------------------------------------------------------------------------------

variable "admin_username" {
  description = "Admin username for the Linux virtual machine. Overrides local default (adminuser)."
  type        = string
  default     = null
}

variable "admin_ssh_public_key" {
  description = "SSH public key content for admin login. Required when disable_password_authentication is true (default)."
  type        = string
  default     = null
}

variable "admin_password" {
  description = "Admin password for the Linux virtual machine. Used only when disable_password_authentication is false."
  type        = string
  default     = null
  sensitive   = true
}

variable "disable_password_authentication" {
  description = "Whether to disable password authentication. Overrides local default (true)."
  type        = bool
  default     = null
}

# ------------------------------------------------------------------------------
# General / Resource Group
# ------------------------------------------------------------------------------

variable "location" {
  description = "Azure region where resources will be deployed. Overrides local default (eastus)."
  type        = string
  default     = null
}

variable "create_resource_group" {
  description = "Whether to create a new resource group. Set to false to reuse an existing resource group specified in resource_group_name. Overrides local default (true)."
  type        = bool
  default     = null
}

variable "resource_group_name" {
  description = "Name of the resource group to create or reuse. Overrides local default (<name>-rg)."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to all taggable resources. Overrides local default ({ Env = \"Dev\", ManagedBy = \"Terraform\" })."
  type        = map(string)
  default     = null
}

# ------------------------------------------------------------------------------
# Networking - Virtual Network & Subnet
# ------------------------------------------------------------------------------

variable "create_vnet" {
  description = "Whether to create a new virtual network. Overrides local default (true when subnet_id is not provided)."
  type        = bool
  default     = null
}

variable "vnet_name" {
  description = "Name of the virtual network to create or reuse. Overrides local default (<name>-vnet)."
  type        = string
  default     = null
}

variable "vnet_address_space" {
  description = "Address space for the virtual network. Overrides local default ([\"10.0.0.0/16\"])."
  type        = list(string)
  default     = null
}

variable "create_subnet" {
  description = "Whether to create a new subnet. Overrides local default (true when subnet_id is not provided)."
  type        = bool
  default     = null
}

variable "subnet_name" {
  description = "Name of the subnet to create. Overrides local default (<name>-snet)."
  type        = string
  default     = null
}

variable "subnet_address_prefixes" {
  description = "Address prefixes for the subnet. Overrides local default ([\"10.0.1.0/24\"])."
  type        = list(string)
  default     = null
}

variable "subnet_id" {
  description = "Existing subnet resource ID to attach the NIC to. When provided, VNet and subnet creation are skipped by default."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Networking - Public IP
# ------------------------------------------------------------------------------

variable "create_public_ip" {
  description = "Whether to create and attach a public IP address. Overrides local default (true when public_ip_id is not provided)."
  type        = bool
  default     = null
}

variable "public_ip_name" {
  description = "Name of the public IP resource. Overrides local default (<name>-pip)."
  type        = string
  default     = null
}

variable "public_ip_allocation_method" {
  description = "Allocation method for the public IP (Static or Dynamic). Overrides local default (Static)."
  type        = string
  default     = null
}

variable "public_ip_sku" {
  description = "SKU of the public IP (Standard or StandardV2; Basic is retired for new resources). Overrides local default (Standard)."
  type        = string
  default     = null

  validation {
    condition     = var.public_ip_sku == null || contains(["Standard", "StandardV2"], var.public_ip_sku)
    error_message = "public_ip_sku must be \"Standard\" or \"StandardV2\"."
  }
}

variable "public_ip_id" {
  description = "Existing public IP resource ID to attach to the NIC. When provided, public IP creation is skipped by default."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Networking - Network Security Group & Rules
# ------------------------------------------------------------------------------

variable "create_nsg" {
  description = "Whether to create a network security group and attach it to the NIC. Overrides local default (true when nsg_id is not provided)."
  type        = bool
  default     = null
}

variable "nsg_name" {
  description = "Name of the network security group. Overrides local default (<name>-nsg)."
  type        = string
  default     = null
}

variable "nsg_id" {
  description = "Existing NSG resource ID to associate with the NIC. When provided, NSG creation is skipped by default."
  type        = string
  default     = null
}

variable "associate_nsg" {
  description = "Whether to associate an NSG with the NIC. Set explicitly to true when passing a same-apply nsg_id with create_nsg = false. Overrides local default (true when create_nsg is true or nsg_id is set)."
  type        = bool
  default     = null
}

variable "ssh_source_address_prefix" {
  description = "Source CIDR/prefix allowed for the default SSH inbound rule (port 22). Restrict this in production. Overrides local default (\"*\")."
  type        = string
  default     = null
}

variable "nsg_rules" {
  description = "Map of NSG security rules to create. Overrides the default SSH, HTTP, HTTPS inbound and allow-all outbound rules."
  type = map(object({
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
  }))
  default = null
}

# ------------------------------------------------------------------------------
# Networking - Network Interface
# ------------------------------------------------------------------------------

variable "nic_name" {
  description = "Name of the network interface. Overrides local default (<name>-nic)."
  type        = string
  default     = null
}

variable "nic_ip_configuration_name" {
  description = "Name of the NIC IP configuration block. Overrides local default (internal)."
  type        = string
  default     = null
}

variable "private_ip_address_allocation" {
  description = "Allocation method for the private IP (Dynamic or Static). Overrides local default (Dynamic)."
  type        = string
  default     = null
}

variable "private_ip_address" {
  description = "Static private IP address when private_ip_address_allocation is set to Static."
  type        = string
  default     = null
}

variable "accelerated_networking_enabled" {
  description = "Enable accelerated networking on the NIC (must be supported by vm_size). Overrides local default (false)."
  type        = bool
  default     = null
}

variable "ip_forwarding_enabled" {
  description = "Enable IP forwarding on the NIC. Overrides local default (false)."
  type        = bool
  default     = null
}

# ------------------------------------------------------------------------------
# Storage Account (Optional - Boot Diagnostics / General Purpose)
# ------------------------------------------------------------------------------

variable "create_storage_account" {
  description = "Whether to create a storage account (used for boot diagnostics when enabled). Overrides local default (false, so Azure-managed boot diagnostics is used with zero naming collisions)."
  type        = bool
  default     = null
}

variable "storage_account_name" {
  description = "Globally unique storage account name (3-24 lowercase alphanumeric chars). Overrides sanitized local default derived from name."
  type        = string
  default     = null

  validation {
    condition     = var.storage_account_name == null || can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3-24 lowercase alphanumeric characters."
  }
}

variable "storage_account_tier" {
  description = "Storage account tier (Standard or Premium). Overrides local default (Standard)."
  type        = string
  default     = null
}

variable "storage_account_replication_type" {
  description = "Storage account replication type (LRS, GRS, RAGRS, ZRS, etc.). Overrides local default (LRS)."
  type        = string
  default     = null
}

variable "storage_account_kind" {
  description = "Storage account kind. Overrides local default (StorageV2)."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Virtual Machine
# ------------------------------------------------------------------------------

variable "vm_name" {
  description = "Name of the Linux virtual machine. Overrides local default (var.name)."
  type        = string
  default     = null
}

variable "computer_name" {
  description = "Guest OS hostname for the VM (max 64 chars). Overrides local default (sanitized vm_name)."
  type        = string
  default     = null
}

variable "vm_size" {
  description = "Azure VM size SKU. Overrides local default (Standard_B1s)."
  type        = string
  default     = null
}

variable "zone" {
  description = "Availability zone for the VM, public IP (when Standard or StandardV2), and managed data disks. Overrides local default (null)."
  type        = string
  default     = null
}

variable "custom_data" {
  description = "Base64-encoded cloud-init or custom script data passed to the VM on launch. Avoid storing long-lived secrets here. Overrides local default (null)."
  type        = string
  default     = null
  sensitive   = true
}

variable "provision_vm_agent" {
  description = "Whether to provision the Azure Linux VM Agent. Overrides local default (true)."
  type        = bool
  default     = null
}

variable "enable_boot_diagnostics" {
  description = "Whether to enable boot diagnostics on the VM. Overrides local default (true)."
  type        = bool
  default     = null
}

variable "boot_diagnostics_storage_account_uri" {
  description = "Existing storage account blob endpoint URI for boot diagnostics. If null and create_storage_account is false, Azure-managed boot diagnostics is used."
  type        = string
  default     = null
}

variable "identity_type" {
  description = "Managed identity type (SystemAssigned, UserAssigned, or 'SystemAssigned, UserAssigned'). Overrides local default (null)."
  type        = string
  default     = null
}

variable "identity_ids" {
  description = "List of User Assigned Identity IDs when identity_type includes UserAssigned. Overrides local default ([])."
  type        = list(string)
  default     = null
}

# ------------------------------------------------------------------------------
# Source Image
# ------------------------------------------------------------------------------

variable "source_image_id" {
  description = "Custom image resource ID. When set, source_image_reference is ignored."
  type        = string
  default     = null
}

variable "source_image_reference" {
  description = "Marketplace image reference object. Overrides local default (RedHat RHEL 8-gen2 latest)."
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = string
  })
  default = null
}

# ------------------------------------------------------------------------------
# OS Disk
# ------------------------------------------------------------------------------

variable "os_disk_name" {
  description = "Name of the OS disk. Overrides local default (<name>-osdisk)."
  type        = string
  default     = null
}

variable "os_disk_caching" {
  description = "Caching type for the OS disk (None, ReadOnly, ReadWrite). Overrides local default (ReadWrite)."
  type        = string
  default     = null
}

variable "os_disk_storage_account_type" {
  description = "Storage account type for the OS disk (Standard_LRS, StandardSSD_LRS, Premium_LRS, etc.). Overrides local default (Premium_LRS)."
  type        = string
  default     = null
}

variable "os_disk_size_gb" {
  description = "Size of the OS disk in GB. Overrides local default (null, uses image default size)."
  type        = number
  default     = null
}

variable "os_disk_write_accelerator_enabled" {
  description = "Whether write accelerator is enabled on the OS disk. Overrides local default (false)."
  type        = bool
  default     = null
}

# ------------------------------------------------------------------------------
# Additional Managed Data Disks
# ------------------------------------------------------------------------------

variable "data_disks" {
  description = "Map of additional managed data disks to create and attach to the VM. Nested defaults in locals.tf: storage_account_type = \"StandardSSD_LRS\", create_option = \"Empty\", caching = \"ReadWrite\", zone = local.zone. Overrides local default ({})."
  type = map(object({
    disk_size_gb         = number
    lun                  = number
    storage_account_type = optional(string)
    create_option        = optional(string)
    caching              = optional(string)
    zone                 = optional(string)
  }))
  default = null
}
