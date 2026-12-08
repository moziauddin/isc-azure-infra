resource "azurerm_resource_group" "rg_synergetic" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    environment = var.environment
  }
}

resource "azurerm_virtual_network" "vnet_synergetic" {
  name                = "vnet-${var.environment}"
  location            = azurerm_resource_group.rg_synergetic.location
  resource_group_name = azurerm_resource_group.rg_synergetic.name
  address_space       = [var.vnet_address_space]

  tags = {
    environment = var.environment
  }
}

resource "azurerm_subnet" "snet_synergetic" {
  name                 = "snet-synergetic"
  resource_group_name  = azurerm_resource_group.rg_synergetic.name
  virtual_network_name = azurerm_virtual_network.vnet_synergetic.name
  address_prefixes     = [var.subnet_address_prefix]
}

resource "azurerm_network_security_group" "sg_synergetic" {
  name                = "nsg-synergetic-${var.environment}"
  location            = azurerm_resource_group.rg_synergetic.location
  resource_group_name = azurerm_resource_group.rg_synergetic.name

  # Allow SSH from a specific IP — replace with your IP or remove for no SSH access

  security_rule {
    name                       = "deny-all-inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowRDPInboundforSyntacks"
    description                = "Allow RDP Inbound for Syntacks"
    access                     = "Allow"
    direction                  = "Inbound"
    destination_port_range     = "3389"
    destination_address_prefix = "*"
    protocol                   = "Tcp"
    priority                   = 1000
    source_port_range          = "*"
    source_address_prefixes    = ["163.47.123.232", "54.253.3.251", "194.193.32.50", "27.32.94.231" ]
  }

  security_rule {
    name                       = "AllowWebToApp"
    description                = "Allow SQL port Inbound from local IP"
    access                     = "Allow"
    direction                  = "Inbound"
    destination_port_range     = "1433"
    destination_address_prefix = "*"
    protocol                   = "Tcp"
    priority                   = 1002
    source_port_range          = "*"
    source_address_prefix      = "10.22.0.100" # Web
  }

  security_rule {
    name                       = "AllowWebTrafficInbound"
    description                = "Allow SQL port Inbound from local IP"
    access                     = "Allow"
    direction                  = "Inbound"
    destination_port_range     = "443"
    destination_address_prefix = "10.22.0.100" # Web
    protocol                   = "Tcp"
    priority                   = 1003
    source_port_range          = "*"
    source_address_prefix      = "*"
  }

  security_rule {
    name                       = "AllowSMBFromTrustedIPs"
    description                = "Allow SMB port 445 from multiple trusted IPs"
    access                     = "Allow"
    direction                  = "Inbound"
    protocol                   = "Tcp"
    priority                   = 1004
    source_port_range          = "*"
    source_address_prefixes    = [  
      "115.70.207.158", # Tes
      "163.47.123.232", # syntacks
      "54.253.3.251", # syntacks
      "194.193.32.50", # isc campus ip
      "119.18.0.124", # Saba home
      "1.157.17.39" # kashifa home
    ]
    destination_port_range     = "445"
    destination_address_prefix = "10.22.0.90" # App and SQL server
  }

  security_rule {
    name                       = "AllowSMBFromWeb"
    description                = "Allow SMB port 445 from Webserver"
    access                     = "Allow"
    direction                  = "Inbound"
    protocol                   = "Tcp"
    priority                   = 1005
    source_port_range          = "*"
    source_address_prefix      = "10.22.0.100" # Web  # list of IPs
    destination_port_range     = "445"
    destination_address_prefix = "10.22.0.90" # App and SQL server
  }

  security_rule {
    name                       = "AllowSQLTrafficFromTrustedIPs"
    description                = "Allow SQL port 1433 from multiple trusted IPs"
    access                     = "Allow"
    direction                  = "Inbound"
    protocol                   = "Tcp"
    priority                   = 1006
    source_port_range          = "*"
    source_address_prefixes    = [  
      "115.70.207.158", # Tes
      "163.47.123.232", # syntacks
      "54.253.3.251", # syntacks
      "194.193.32.50", # isc campus ip
      "119.18.0.124", # Saba home
      "1.157.17.39" # kashifa home
    ]
    destination_port_range     = "1433"
    destination_address_prefix = "10.22.0.90" # App and SQL server
  }

  security_rule {
    name                       = "AllowSQLUdpTrafficFromTrustedIPs"
    description                = "Allow SQL UDP port 1434 from multiple trusted IPs"
    access                     = "Allow"
    direction                  = "Inbound"
    protocol                   = "Udp"
    priority                   = 1007
    source_port_range          = "*"
    source_address_prefixes    = [  
      "115.70.207.158", # Tes
      "163.47.123.232", # syntacks
      "54.253.3.251", # syntacks
      "194.193.32.50", # isc campus ip
      "119.18.0.124", # saba home
      "1.157.17.39" # kashifa home
    ]
    destination_port_range     = "1434"
    destination_address_prefix = "10.22.0.90" # App and SQL server
  }

  tags = {
    environment = var.environment
  }
}

resource "azurerm_subnet_network_security_group_association" "nsg_assoc_synergetic" {
  subnet_id                 = azurerm_subnet.snet_synergetic.id
  network_security_group_id = azurerm_network_security_group.sg_synergetic.id
}