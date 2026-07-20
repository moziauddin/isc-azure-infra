# Create the public IP
resource "azurerm_public_ip" "pip_syn_appserver" {
  name                = "pip-syn-appserver"
  location            = azurerm_resource_group.rg_synergetic.location
  resource_group_name = azurerm_resource_group.rg_synergetic.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    environment = var.environment
  }
}

# Create the etwork interface
resource "azurerm_network_interface" "nic_syn_appserver" {
  name                = "nic-appserver-${var.environment}"
  location            = azurerm_resource_group.rg_synergetic.location
  resource_group_name = azurerm_resource_group.rg_synergetic.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.snet_synergetic.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.private_ip_appserver
    public_ip_address_id          = azurerm_public_ip.pip_syn_appserver.id
  }

  tags = {
    environment = var.environment
  }
}

resource "azurerm_windows_virtual_machine" "vm_syn_appserver" {
  name                              = "vm-app-${var.environment}"
  computer_name                     = "ISC-SYN-APP"
  location                          = azurerm_resource_group.rg_synergetic.location
  resource_group_name               = azurerm_resource_group.rg_synergetic.name
  size                              = "Standard_B8as_v2"
  admin_username                    = var.admin_username
  admin_password                    = data.azurerm_key_vault_secret.sv_server_password.value
  vm_agent_platform_updates_enabled = true

  # Disable SSH key auth if using password — set to true and add ssh_key block for key-based auth
  license_type        = "Windows_Server" 

  network_interface_ids = [
    azurerm_network_interface.nic_syn_appserver.id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 127
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2025-Datacenter"
    version   = "latest"
  }

  tags = {
    environment = var.environment
    role        = "server"
  }
}

# Create the SQL data disk
resource "azurerm_managed_disk" "dsk_syn_appserver_sqldata" {
  name                 = "syn-appserver-sqldata"
  location             = azurerm_resource_group.rg_synergetic.location
  resource_group_name  = azurerm_resource_group.rg_synergetic.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 60

  tags = {
    environment = var.environment
  }
}

# Attach the SL data disk to the VM
resource "azurerm_virtual_machine_data_disk_attachment" "da_syn_appserver_sqldata" {
  managed_disk_id    = azurerm_managed_disk.dsk_syn_appserver_sqldata.id
  virtual_machine_id = azurerm_windows_virtual_machine.vm_syn_appserver.id
  lun                = 0
  caching            = "ReadWrite"
}

# Create the SQL data disk
resource "azurerm_managed_disk" "dsk_syn_appserver_tr_tmp_log" {
  name                 = "syn-appserver-trtmp-logs"
  location             = azurerm_resource_group.rg_synergetic.location
  resource_group_name  = azurerm_resource_group.rg_synergetic.name
  storage_account_type = "StandardSSD_LRS"
  create_option        = "Empty"
  disk_size_gb         = 60

  tags = {
    environment = var.environment
  }
}

# Attach the SL data disk to the VM
resource "azurerm_virtual_machine_data_disk_attachment" "da_syn_appserver_tr_tmp_log" {
  managed_disk_id    = azurerm_managed_disk.dsk_syn_appserver_tr_tmp_log.id
  virtual_machine_id = azurerm_windows_virtual_machine.vm_syn_appserver.id
  lun                = 1
  caching            = "ReadWrite"
}


# Create the SQL data disk
resource "azurerm_managed_disk" "dsk_syn_appserver_sql_bak_log" {
  name                 = "syn-appserver-sql-backup"
  location             = azurerm_resource_group.rg_synergetic.location
  resource_group_name  = azurerm_resource_group.rg_synergetic.name
  storage_account_type = "StandardSSD_LRS"
  create_option        = "Empty"
  disk_size_gb         = 80

  tags = {
    environment = var.environment
  }
}

# Attach the SL data disk to the VM
resource "azurerm_virtual_machine_data_disk_attachment" "da_syn_appserver_sql_bak_log" {
  managed_disk_id    = azurerm_managed_disk.dsk_syn_appserver_sql_bak_log.id
  virtual_machine_id = azurerm_windows_virtual_machine.vm_syn_appserver.id
  lun                = 2
  caching            = "ReadWrite"
}