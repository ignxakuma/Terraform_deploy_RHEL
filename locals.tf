locals {
  # ----------------------------------------------------------------------------
  # Module Metadata
  # ----------------------------------------------------------------------------
  terraform_module_name    = "terraform-module-rhel-vm"
  terraform_module_version = "2.0.0"

  # ----------------------------------------------------------------------------
  # Global Context & Naming Normalization
  # ----------------------------------------------------------------------------
  app_name    = lower(trimspace(var.APP_NAME))
  environment = lower(trimspace(try(var.virtual_machine.environment, null) != null ? var.virtual_machine.environment : var.ENVIRONMENT))
  location    = try(var.virtual_machine.location, null) != null ? var.virtual_machine.location : var.LOCATION
  name_prefix = trim(replace(lower("${local.app_name}-${local.environment}"), "/[^a-z0-9-]/", "-"), "-")

  # Ecosystem map lookup keys
  resource_group_key                 = try(var.virtual_machine.resource_group_key, null) != null ? var.virtual_machine.resource_group_key : "Backend"
  virtual_network_key                = try(var.virtual_machine.virtual_network_key, null) != null ? var.virtual_machine.virtual_network_key : "${local.environment}-vnet"
  subnet_key                         = try(var.virtual_machine.subnet_key, null) != null ? var.virtual_machine.subnet_key : "${local.environment}-vm-subnet"
  private_endpoint_subnet_key        = "${local.environment}-private-endpoint-subnet"
  private_endpoint_subnet_routed_key = "${local.environment}-private-endpoint-subnet-routed"

  # Lookups from cross-module maps
  existing_resource_group = try(var.resource_group[local.resource_group_key], null)
  existing_vnet           = try(var.virtual_network[local.virtual_network_key], null)
  existing_subnet         = try(local.existing_vnet.subnet[local.subnet_key], null)

  # ----------------------------------------------------------------------------
  # Standard Tagging (merged in standard order)
  # ----------------------------------------------------------------------------
  main_tags = merge(
    {
      environment              = local.environment
      app_name                 = local.app_name
      terraform_module_name    = local.terraform_module_name
      terraform_module_version = local.terraform_module_version
    },
    var.BUSINESS != null ? { business = lower(var.BUSINESS) } : {}
  )

  default_controlTower_tags = {
    availability    = "medium"
    integrity       = "medium"
    confidentiality = "internal"
    traceability    = "medium"
    spoke_type      = var.SPOKE_TYPE != null ? lower(var.SPOKE_TYPE) : "private"
  }

  controlTower_tags = var.controlTower_tags != null ? var.controlTower_tags : (
    try(var.virtual_machine.controlTower_tags, null) != null ? var.virtual_machine.controlTower_tags : local.default_controlTower_tags
  )

  datadog_tags = var.DATADOG_SUPERVISION_TAGS != null ? var.DATADOG_SUPERVISION_TAGS : {}

  tags = merge(
    local.main_tags,
    local.controlTower_tags,
    local.datadog_tags,
    var.tags != null ? var.tags : {},
    try(var.virtual_machine.tags, null) != null ? var.virtual_machine.tags : {}
  )

  # ----------------------------------------------------------------------------
  # Hardening & Private-by-Default Posture
  # ----------------------------------------------------------------------------
  default_public_network_access_enabled = (
    var.HARDENING_ENABLED == false && var.SPOKE_TYPE != null && lower(var.SPOKE_TYPE) == "public"
    ? true
    : false
  )

  # ----------------------------------------------------------------------------
  # Canonical Default NSG Rules (for_each map)
  # ----------------------------------------------------------------------------
  ssh_source_address_prefix = try(var.virtual_machine.ssh_source_address_prefix, null) != null ? var.virtual_machine.ssh_source_address_prefix : "VirtualNetwork"

  default_nsg_rules = {
    "${local.environment}-allow-ssh-inbound" = {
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
      description                  = "Allow SSH inbound from configured prefix (defaults to VirtualNetwork)"
    }
    "${local.environment}-allow-all-outbound" = {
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
      description                  = "Allow outbound traffic (low priority so custom deny rules override)"
    }
  }

  # ----------------------------------------------------------------------------
  # Canonical virtual_machine Object
  # ----------------------------------------------------------------------------
  vm_name = lower(
    try(var.virtual_machine.name, null) != null
    ? var.virtual_machine.name
    : "${local.name_prefix}-vm"
  )

  vm_key = "${local.environment}-${local.vm_name}"

  default_source_image_reference = {
    publisher = "RedHat"
    offer     = "RHEL"
    sku       = "8-gen2"
    version   = "latest"
  }

  disable_password_authentication = (
    try(var.virtual_machine.disable_password_authentication, null) != null
    ? var.virtual_machine.disable_password_authentication
    : true
  )

  virtual_machine = {
    key                             = local.vm_key
    name                            = local.vm_name
    computer_name                   = try(var.virtual_machine.computer_name, null) != null ? var.virtual_machine.computer_name : trim(substr(replace(local.vm_name, "/[^a-zA-Z0-9-]/", ""), 0, 64), "-")
    environment                     = local.environment
    location                        = local.location
    size                            = try(var.virtual_machine.size, null) != null ? var.virtual_machine.size : "Standard_B1s"
    zone                            = try(var.virtual_machine.zone, null)
    admin_username                  = try(var.virtual_machine.admin_username, null) != null ? var.virtual_machine.admin_username : "adminuser"
    admin_ssh_public_key            = var.admin_ssh_public_key
    disable_password_authentication = local.disable_password_authentication
    admin_password                  = local.disable_password_authentication ? null : var.admin_password
    custom_data                     = var.custom_data
    provision_vm_agent              = try(var.virtual_machine.provision_vm_agent, null) != null ? var.virtual_machine.provision_vm_agent : true
    enable_boot_diagnostics         = try(var.virtual_machine.enable_boot_diagnostics, null) != null ? var.virtual_machine.enable_boot_diagnostics : true
    boot_diagnostics_storage_uri    = try(var.virtual_machine.boot_diagnostics_storage_uri, null)
    source_image_id                 = try(var.virtual_machine.source_image_id, null)
    source_image_reference = (
      try(var.virtual_machine.source_image_reference, null) != null
      ? var.virtual_machine.source_image_reference
      : local.default_source_image_reference
    )
    os_disk = {
      name                      = try(var.virtual_machine.os_disk.name, null) != null ? var.virtual_machine.os_disk.name : "${local.vm_name}-osdisk"
      caching                   = try(var.virtual_machine.os_disk.caching, null) != null ? var.virtual_machine.os_disk.caching : "ReadWrite"
      storage_account_type      = try(var.virtual_machine.os_disk.storage_account_type, null) != null ? var.virtual_machine.os_disk.storage_account_type : "Premium_LRS"
      disk_size_gb              = try(var.virtual_machine.os_disk.disk_size_gb, null)
      write_accelerator_enabled = try(var.virtual_machine.os_disk.write_accelerator_enabled, null) != null ? var.virtual_machine.os_disk.write_accelerator_enabled : false
    }
    identity = {
      type         = try(var.virtual_machine.identity.type, null) != null ? var.virtual_machine.identity.type : "SystemAssigned"
      identity_ids = try(var.virtual_machine.identity.identity_ids, null) != null ? var.virtual_machine.identity.identity_ids : []
    }
    resource_group_name = lower(
      try(var.virtual_machine.resource_group_name, null) != null
      ? var.virtual_machine.resource_group_name
      : (try(local.existing_resource_group.name, null) != null ? local.existing_resource_group.name : "${local.name_prefix}-rg")
    )
    vnet_name = lower(
      try(var.virtual_machine.vnet_name, null) != null
      ? var.virtual_machine.vnet_name
      : (try(local.existing_vnet.name, null) != null ? local.existing_vnet.name : "${local.name_prefix}-vnet")
    )
    vnet_address_space      = try(var.virtual_machine.vnet_address_space, null) != null ? var.virtual_machine.vnet_address_space : ["10.0.0.0/16"]
    subnet_name             = lower(try(var.virtual_machine.subnet_name, null) != null ? var.virtual_machine.subnet_name : "${local.name_prefix}-snet")
    subnet_address_prefixes = try(var.virtual_machine.subnet_address_prefixes, null) != null ? var.virtual_machine.subnet_address_prefixes : ["10.0.1.0/24"]
    subnet_id               = try(var.virtual_machine.subnet_id, null) != null ? var.virtual_machine.subnet_id : try(local.existing_subnet.id, null)
    public_ip_name          = lower(try(var.virtual_machine.public_ip_name, null) != null ? var.virtual_machine.public_ip_name : "${local.vm_name}-pip")
    public_ip_allocation    = try(var.virtual_machine.public_ip_allocation_method, null) != null ? var.virtual_machine.public_ip_allocation_method : "Static"
    public_ip_sku           = try(var.virtual_machine.public_ip_sku, null) != null ? var.virtual_machine.public_ip_sku : "Standard"
    public_ip_id            = try(var.virtual_machine.public_ip_id, null)
    nsg_name                = lower(try(var.virtual_machine.nsg_name, null) != null ? var.virtual_machine.nsg_name : "${local.vm_name}-nsg")
    nsg_id                  = try(var.virtual_machine.nsg_id, null)
    nsg_rules               = try(var.virtual_machine.nsg_rules, null) != null ? var.virtual_machine.nsg_rules : local.default_nsg_rules
    nic_name                = lower(try(var.virtual_machine.nic_name, null) != null ? var.virtual_machine.nic_name : "${local.vm_name}-nic")
    nic_ip_config_name      = lower(try(var.virtual_machine.nic_ip_configuration_name, null) != null ? var.virtual_machine.nic_ip_configuration_name : "internal")
    private_ip_allocation   = try(var.virtual_machine.private_ip_address_allocation, null) != null ? var.virtual_machine.private_ip_address_allocation : "Dynamic"
    private_ip_address = (
      (try(var.virtual_machine.private_ip_address_allocation, null) != null ? var.virtual_machine.private_ip_address_allocation : "Dynamic") == "Static"
      ? try(var.virtual_machine.private_ip_address, null)
      : null
    )
    accelerated_networking_enabled = try(var.virtual_machine.accelerated_networking_enabled, null) != null ? var.virtual_machine.accelerated_networking_enabled : false
    ip_forwarding_enabled          = try(var.virtual_machine.ip_forwarding_enabled, null) != null ? var.virtual_machine.ip_forwarding_enabled : false
  }

  public_ip_zones = local.virtual_machine.public_ip_sku != "Basic" && local.virtual_machine.zone != null ? [local.virtual_machine.zone] : null

  # ----------------------------------------------------------------------------
  # Create-vs-Reuse Flags (deterministic map keys for for_each)
  # ----------------------------------------------------------------------------
  create_resource_group = (
    try(var.virtual_machine.create_resource_group, null) != null
    ? var.virtual_machine.create_resource_group
    : local.existing_resource_group == null
  )

  create_vnet = (
    try(var.virtual_machine.create_vnet, null) != null
    ? var.virtual_machine.create_vnet
    : (try(var.virtual_machine.subnet_id, null) == null && local.existing_vnet == null)
  )

  create_subnet = (
    try(var.virtual_machine.create_subnet, null) != null
    ? var.virtual_machine.create_subnet
    : (try(var.virtual_machine.subnet_id, null) == null && local.existing_subnet == null)
  )

  create_public_ip = (
    try(var.virtual_machine.create_public_ip, null) != null
    ? var.virtual_machine.create_public_ip
    : false
  )

  create_nsg = (
    try(var.virtual_machine.create_nsg, null) != null
    ? var.virtual_machine.create_nsg
    : (try(var.virtual_machine.nsg_id, null) == null)
  )

  associate_nsg = (
    try(var.virtual_machine.associate_nsg, null) != null
    ? var.virtual_machine.associate_nsg
    : (local.create_nsg || try(var.virtual_machine.nsg_id, null) != null)
  )

  # Deterministic collection maps (${environment}-${name})
  resource_group_map = local.create_resource_group ? { "${local.environment}-${local.virtual_machine.resource_group_name}" = local.virtual_machine.resource_group_name } : {}
  vnet_map           = local.create_vnet ? { (local.virtual_network_key) = local.virtual_machine.vnet_name } : {}
  subnet_map         = local.create_subnet ? { (local.subnet_key) = local.virtual_machine.subnet_name } : {}
  public_ip_map      = local.create_public_ip ? { "${local.environment}-${local.virtual_machine.public_ip_name}" = local.virtual_machine.public_ip_name } : {}
  nsg_map            = local.create_nsg ? { "${local.environment}-${local.virtual_machine.nsg_name}" = local.virtual_machine.nsg_name } : {}
  nic_map            = { "${local.environment}-${local.virtual_machine.nic_name}" = local.virtual_machine.nic_name }
  nsg_assoc_map      = local.associate_nsg ? local.nic_map : {}
  vm_map             = { (local.vm_key) = local.virtual_machine }

  # ----------------------------------------------------------------------------
  # Canonical Optional Storage Account Object
  # ----------------------------------------------------------------------------
  storage_account_enabled = try(var.storage_account.enabled, null) != null ? var.storage_account.enabled : false
  sanitized_storage_name  = substr(lower(replace("${local.name_prefix}sa", "/[^a-z0-9]/", "")), 0, 24)

  storage_account = {
    enabled                       = local.storage_account_enabled
    name                          = try(var.storage_account.name, null) != null ? lower(var.storage_account.name) : local.sanitized_storage_name
    account_tier                  = try(var.storage_account.account_tier, null) != null ? var.storage_account.account_tier : "Standard"
    account_replication_type      = try(var.storage_account.account_replication_type, null) != null ? var.storage_account.account_replication_type : "LRS"
    account_kind                  = try(var.storage_account.account_kind, null) != null ? var.storage_account.account_kind : "StorageV2"
    public_network_access_enabled = try(var.storage_account.public_network_access_enabled, null) != null ? var.storage_account.public_network_access_enabled : local.default_public_network_access_enabled
    shared_access_key_enabled     = try(var.storage_account.shared_access_key_enabled, null) != null ? var.storage_account.shared_access_key_enabled : false
    private_endpoint_enabled      = try(var.storage_account.private_endpoint_enabled, null) != null ? var.storage_account.private_endpoint_enabled : local.storage_account_enabled
  }

  storage_account_key = "${local.environment}-${local.storage_account.name}"
  storage_account_map = local.storage_account.enabled ? { (local.storage_account_key) = local.storage_account } : {}

  # ----------------------------------------------------------------------------
  # Canonical Managed Data Disks Map (${environment}-${name})
  # ----------------------------------------------------------------------------
  data_disks = {
    for disk_key, disk in var.data_disks : "${local.environment}-${lower(disk_key)}" => {
      name                          = lower("${local.vm_name}-${disk_key}")
      disk_size_gb                  = disk.disk_size_gb
      lun                           = disk.lun
      storage_account_type          = disk.storage_account_type != null ? disk.storage_account_type : "StandardSSD_LRS"
      create_option                 = disk.create_option != null ? disk.create_option : "Empty"
      caching                       = disk.caching != null ? disk.caching : "ReadWrite"
      zone                          = disk.zone != null ? disk.zone : local.virtual_machine.zone
      public_network_access_enabled = disk.public_network_access_enabled != null ? disk.public_network_access_enabled : false
      network_access_policy         = disk.network_access_policy != null ? disk.network_access_policy : "DenyAll"
    }
  }

  # ----------------------------------------------------------------------------
  # Shared Module Integration Objects (Private Endpoint & Diagnostic Setting)
  # ----------------------------------------------------------------------------
  private_endpoint = (
    local.storage_account.enabled && local.storage_account.private_endpoint_enabled
    ? {
      "${local.environment}-${local.storage_account.name}-blob-pe" = {
        name                           = "${local.storage_account.name}-blob-pe"
        target_resource_id             = azurerm_storage_account.this[local.storage_account_key].id
        subresource_names              = ["blob"]
        virtual_network_key            = local.virtual_network_key
        subnet_key                     = local.private_endpoint_subnet_key
        routed_subnet_key              = local.private_endpoint_subnet_routed_key
        private_dns_zone_key           = "privatelink.blob.core.windows.net"
        private_dns_zone_id            = try(local.existing_vnet.private_dns_zone["privatelink.blob.core.windows.net"].id, null)
        resource_group_key             = local.resource_group_key
        location                       = local.effective_location
        tags                           = local.tags
        shared_module_recommendation   = "terraform-module-privateEndpoint"
      }
    }
    : {}
  )

  log_analytics_workspace_key = coalesce(
    try(var.virtual_machine.log_analytics_workspace_key, null),
    try(var.monitoring.log_analytics_workspace_key, null),
    "default"
  )

  diagnostic_setting_workspace_id = (
    try(var.monitoring.log_analytics_workspace_id, null) != null
    ? var.monitoring.log_analytics_workspace_id
    : try(var.log_analytics_workspace[local.log_analytics_workspace_key].id, null)
  )

  diagnostic_setting = {
    enabled                      = try(var.monitoring.enabled, null) != null ? var.monitoring.enabled : (local.diagnostic_setting_workspace_id != null)
    name                         = "${local.vm_name}-diag"
    target_resource_id           = azurerm_linux_virtual_machine.this[local.vm_key].id
    log_analytics_workspace_key  = local.log_analytics_workspace_key
    log_analytics_workspace_id   = local.diagnostic_setting_workspace_id
    retention_in_days            = try(var.monitoring.retention_in_days, null) != null ? var.monitoring.retention_in_days : 30
    shared_module_recommendation = "terraform-module-diagnosticSetting"
  }

  # ----------------------------------------------------------------------------
  # Effective Resource References (Create vs. Reuse Existing)
  # ----------------------------------------------------------------------------
  rg_map_key  = "${local.environment}-${local.virtual_machine.resource_group_name}"
  pip_map_key = "${local.environment}-${local.virtual_machine.public_ip_name}"
  nsg_map_key = "${local.environment}-${local.virtual_machine.nsg_name}"
  nic_map_key = "${local.environment}-${local.virtual_machine.nic_name}"

  effective_resource_group_id   = local.create_resource_group ? azurerm_resource_group.this[local.rg_map_key].id : try(local.existing_resource_group.id, null)
  effective_resource_group_name = local.create_resource_group ? azurerm_resource_group.this[local.rg_map_key].name : local.virtual_machine.resource_group_name
  effective_location            = local.create_resource_group ? azurerm_resource_group.this[local.rg_map_key].location : (try(local.existing_resource_group.location, null) != null ? local.existing_resource_group.location : local.location)
  effective_vnet_id             = local.create_vnet ? azurerm_virtual_network.this[local.virtual_network_key].id : try(local.existing_vnet.id, null)
  effective_vnet_name = (
    local.create_vnet
    ? azurerm_virtual_network.this[local.virtual_network_key].name
    : (try(var.virtual_machine.vnet_name, null) != null || try(local.existing_vnet.name, null) != null ? local.virtual_machine.vnet_name : null)
  )
  effective_subnet_id = (
    local.virtual_machine.subnet_id != null
    ? local.virtual_machine.subnet_id
    : (local.create_subnet ? azurerm_subnet.this[local.subnet_key].id : null)
  )
  effective_public_ip_id = (
    local.virtual_machine.public_ip_id != null
    ? local.virtual_machine.public_ip_id
    : (local.create_public_ip ? azurerm_public_ip.this[local.pip_map_key].id : null)
  )
  effective_nsg_id = (
    local.virtual_machine.nsg_id != null
    ? local.virtual_machine.nsg_id
    : (local.create_nsg ? azurerm_network_security_group.this[local.nsg_map_key].id : null)
  )
  effective_boot_diagnostics_storage_uri = (
    local.virtual_machine.boot_diagnostics_storage_uri != null
    ? local.virtual_machine.boot_diagnostics_storage_uri
    : (local.storage_account.enabled ? azurerm_storage_account.this[local.storage_account_key].primary_blob_endpoint : null)
  )
}
