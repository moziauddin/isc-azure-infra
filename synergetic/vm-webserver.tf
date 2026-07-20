# Create the public IP
resource "azurerm_public_ip" "pip_syn_webserver" {
  name                = "pip-syn-webserver"
  location            = azurerm_resource_group.rg_synergetic.location
  resource_group_name = azurerm_resource_group.rg_synergetic.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    environment = var.environment
  }
}

# Create the etwork interface
resource "azurerm_network_interface" "nic_syn_webserver" {
  name                = "nic-webserver-${var.environment}"
  location            = azurerm_resource_group.rg_synergetic.location
  resource_group_name = azurerm_resource_group.rg_synergetic.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.snet_synergetic.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.private_ip_webserver
    public_ip_address_id          = azurerm_public_ip.pip_syn_webserver.id
  }

  tags = {
    environment = var.environment
  }
}

resource "azurerm_windows_virtual_machine" "vm_syn_webserver" {
  name                              = "vm-web-${var.environment}"
  computer_name                     = "ISC-SYN-WEB"
  location                          = azurerm_resource_group.rg_synergetic.location
  resource_group_name               = azurerm_resource_group.rg_synergetic.name
  size                              = "Standard_B2s_v2"
  admin_username                    = var.admin_username
  admin_password                    = data.azurerm_key_vault_secret.sv_server_password.value
  vm_agent_platform_updates_enabled = true

  # Disable SSH key auth if using password — set to true and add ssh_key block for key-based auth
  license_type        = "Windows_Server" 

  network_interface_ids = [
    azurerm_network_interface.nic_syn_webserver.id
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

# Create the data disk
# resource "azurerm_managed_disk" "dsk_syn_webserver_data" {
#   name                 = "syn-webserver-data"
#   location             = azurerm_resource_group.rg_synergetic.location
#   resource_group_name  = azurerm_resource_group.rg_synergetic.name
#   storage_account_type = "Standard_LRS"
#   create_option        = "Empty"
#   disk_size_gb         = 20

#   tags = {
#     environment = var.environment
#   }
# }

# # Attach the data disk to the VM
# resource "azurerm_virtual_machine_data_disk_attachment" "da_syn_webserver_data" {
#   managed_disk_id    = azurerm_managed_disk.dsk_syn_webserver_data.id
#   virtual_machine_id = azurerm_windows_virtual_machine.vm_syn_webserver.id
#   lun                = 0
#   caching            = "ReadWrite"
# }