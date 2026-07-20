inputs = {
    location            = "australiacentral"
    environment         = "prod"
    resource_group_name = "isc-synergetic"
    admin_username      = "iscadmin"
    admin_password      = ""
    vnet_address_space  = "10.22.0.0/16"
    subnet_address_prefix = "10.22.0.0/24"
    private_ip_webserver  = "10.22.0.100"
    private_ip_appserver  = "10.22.0.90"
}