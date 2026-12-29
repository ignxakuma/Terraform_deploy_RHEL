locals {
  # ----------------------------------------------------------------------------
  # General & Resource Group
  # ----------------------------------------------------------------------------
  location              = var.location != null ? var.location : "eastus"
  create_resource_group = var.create_resource_group != null ? var.create_resource_group : true
  resource_group_name   = var.resource_group_name != null ? var.resource_group_name : "${var.name}-rg"

  default_tags = {
    Env       = "Dev"
    ManagedBy = "Terraform"
  }
  tags = var.tags != null ? var.tags : local.default_tags

  # ----------------------------------------------------------------------------
  # Authentication
  # ----------------------------------------------------------------------------
  admin_username                  = var.admin_username != null ? var.admin_username : "adminuser"
  admin_ssh_public_key            = var.admin_ssh_public_key != null ? var.admin_ssh_public_key : null
  disable_password_authentication = var.disable_password_authentication != null ? var.disable_password_authentication : true
  admin_password                  = local.disable_password_authentication ? null : var.admin_password

  # ----------------------------------------------------------------------------
  # Networking - Virtual Network & Subnet
  # ----------------------------------------------------------------------------
  create_vnet        = var.create_vnet != null ? var.create_vnet : (var.subnet_id == null ? true : false)
  vnet_name          = var.vnet_name != null ? var.vnet_name : "${var.name}-vnet"
  vnet_address_space = var.vnet_address_space != null ? var.vnet_address_space : ["10.0.0.0/16"]

  create_subnet           = var.create_subnet != null ? var.create_subnet : (var.subnet_id == null ? true : false)
  subnet_name             = var.subnet_name != null ? var.subnet_name : "${var.name}-snet"
  subnet_address_prefixes = var.subnet_address_prefixes != null ? var.subnet_address_prefixes : ["10.0.1.0/24"]

  # ----------------------------------------------------------------------------
  # Networking - Public IP
  # ----------------------------------------------------------------------------
  create_public_ip            = var.create_public_ip != null ? var.create_public_ip : (var.public_ip_id == null ? true : false)
  public_ip_name              = var.public_ip_name != null ? var.public_ip_name : "${var.name}-pip"
  public_ip_allocation_method = var.public_ip_allocation_method != null ? var.public_ip_allocation_method : "Static"
  public_ip_sku               = var.public_ip_sku != null ? var.public_ip_sku : "Standard"
  public_ip_zones             = local.public_ip_sku != "Basic" && local.zone != null ? [local.zone] : null

  # ----------------------------------------------------------------------------
  # Networking - Network Security Group & Rules
  # ----------------------------------------------------------------------------
  create_nsg                = var.create_nsg != null ? var.create_nsg : (var.nsg_id == null ? true : false)
  nsg_name                  = var.nsg_name != null ? var.nsg_name : "${var.name}-nsg"
  associate_nsg             = var.associate_nsg != null ? var.associate_nsg : (local.create_nsg || var.nsg_id != null)
  ssh_source_address_prefix = var.ssh_source_address_prefix != null ? var.ssh_source_address_prefix : "*"

  default_nsg_rules = {
    allow-ssh-inbound = {
      priority                     = 100
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_port_ranges           = null
      destination_port_range       = "22"
      destination_port_ranges      = null
      source_address_prefix        = local.ssh_source_address_prefix
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      description                  = "Allow inbound SSH traffic"
    }
    allow-http-inbound = {
      priority                     = 101
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_port_ranges           = null
      destination_port_range       = "80"
      destination_port_ranges      = null
      source_address_prefix        = "*"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      description                  = "Allow inbound HTTP traffic"
    }
    allow-https-inbound = {
      priority                     = 102
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_port_ranges           = null
      destination_port_range       = "443"
      destination_port_ranges      = null
      source_address_prefix        = "*"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      description                  = "Allow inbound HTTPS traffic"
    }
    allow-all-outbound = {
      priority                     = 4096
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_port_ranges           = null
      destination_port_range       = "*"
      destination_port_ranges      = null
      source_address_prefix        = "*"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      description                  = "Allow all outbound traffic"
    }
  }
  nsg_rules = var.nsg_rules != null ? var.nsg_rules : local.default_nsg_rules

  # ----------------------------------------------------------------------------
  # Networking - Network Interface
  # ----------------------------------------------------------------------------
  nic_name                       = var.nic_name != null ? var.nic_name : "${var.name}-nic"
  nic_ip_configuration_name      = var.nic_ip_configuration_name != null ? var.nic_ip_configuration_name : "internal"
  private_ip_address_allocation  = var.private_ip_address_allocation != null ? var.private_ip_address_allocation : "Dynamic"
  private_ip_address             = local.private_ip_address_allocation == "Static" ? var.private_ip_address : null
  accelerated_networking_enabled = var.accelerated_networking_enabled != null ? var.accelerated_networking_enabled : false
  ip_forwarding_enabled          = var.ip_forwarding_enabled != null ? var.ip_forwarding_enabled : false

  # ----------------------------------------------------------------------------
  # Storage Account (Optional - Boot Diagnostics / General Purpose)
  # ----------------------------------------------------------------------------
  create_storage_account           = var.create_storage_account != null ? var.create_storage_account : false
  sanitized_storage_name           = substr(lower(replace("${var.name}sa", "/[^a-zA-Z0-9]/", "")), 0, 24)
  storage_account_name             = var.storage_account_name != null ? var.storage_account_name : local.sanitized_storage_name
  storage_account_tier             = var.storage_account_tier != null ? var.storage_account_tier : "Standard"
  storage_account_replication_type = var.storage_account_replication_type != null ? var.storage_account_replication_type : "LRS"
  storage_account_kind             = var.storage_account_kind != null ? var.storage_account_kind : "StorageV2"

  # ----------------------------------------------------------------------------
  # Virtual Machine
  # ----------------------------------------------------------------------------
  vm_name            = var.vm_name != null ? var.vm_name : var.name
  computer_name      = var.computer_name != null ? var.computer_name : trim(substr(replace(local.vm_name, "/[^a-zA-Z0-9-]/", ""), 0, 64), "-")
  vm_size            = var.vm_size != null ? var.vm_size : "Standard_B1s"
  zone               = var.zone != null ? var.zone : null
  custom_data        = var.custom_data != null ? var.custom_data : null
  provision_vm_agent = var.provision_vm_agent != null ? var.provision_vm_agent : true

  enable_boot_diagnostics = var.enable_boot_diagnostics != null ? var.enable_boot_diagnostics : true
  identity_type           = var.identity_type != null ? var.identity_type : null
  identity_ids            = var.identity_ids != null ? var.identity_ids : []

  # ----------------------------------------------------------------------------
  # Source Image
  # ----------------------------------------------------------------------------
  default_source_image_reference = {
    publisher = "RedHat"
    offer     = "RHEL"
    sku       = "8-gen2"
    version   = "latest"
  }
  source_image_id        = var.source_image_id != null ? var.source_image_id : null
  source_image_reference = var.source_image_reference != null ? var.source_image_reference : local.default_source_image_reference

  # ----------------------------------------------------------------------------
  # OS Disk
  # ----------------------------------------------------------------------------
  os_disk_name                      = var.os_disk_name != null ? var.os_disk_name : "${local.vm_name}-osdisk"
  os_disk_caching                   = var.os_disk_caching != null ? var.os_disk_caching : "ReadWrite"
  os_disk_storage_account_type      = var.os_disk_storage_account_type != null ? var.os_disk_storage_account_type : "Premium_LRS"
  os_disk_size_gb                   = var.os_disk_size_gb != null ? var.os_disk_size_gb : null
  os_disk_write_accelerator_enabled = var.os_disk_write_accelerator_enabled != null ? var.os_disk_write_accelerator_enabled : false

  # ----------------------------------------------------------------------------
  # Additional Managed Data Disks
  # ----------------------------------------------------------------------------
  data_disks = var.data_disks != null ? {
    for disk_key, disk in var.data_disks : disk_key => {
      disk_size_gb         = disk.disk_size_gb
      lun                  = disk.lun
      storage_account_type = disk.storage_account_type != null ? disk.storage_account_type : "StandardSSD_LRS"
      create_option        = disk.create_option != null ? disk.create_option : "Empty"
      caching              = disk.caching != null ? disk.caching : "ReadWrite"
      zone                 = disk.zone != null ? disk.zone : local.zone
    }
  } : {}

  # ----------------------------------------------------------------------------
  # Effective Resource References (Create vs. Reuse Existing)
  # ----------------------------------------------------------------------------
  effective_resource_group_name = local.create_resource_group ? azurerm_resource_group.this[0].name : local.resource_group_name
  effective_location            = local.create_resource_group ? azurerm_resource_group.this[0].location : local.location
  effective_vnet_name           = local.create_vnet ? azurerm_virtual_network.this[0].name : (var.vnet_name != null ? local.vnet_name : null)
  effective_subnet_id           = var.subnet_id != null ? var.subnet_id : (local.create_subnet ? azurerm_subnet.this[0].id : null)
  effective_public_ip_id        = var.public_ip_id != null ? var.public_ip_id : (local.create_public_ip ? azurerm_public_ip.this[0].id : null)
  effective_nsg_id              = var.nsg_id != null ? var.nsg_id : (local.create_nsg ? azurerm_network_security_group.this[0].id : null)

  effective_boot_diagnostics_storage_account_uri = (
    var.boot_diagnostics_storage_account_uri != null
    ? var.boot_diagnostics_storage_account_uri
    : (local.create_storage_account ? azurerm_storage_account.this[0].primary_blob_endpoint : null)
  )
}
