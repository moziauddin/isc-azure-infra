## Azure Infrastructure with Terraform

Setup Guide: Servers, Networking & Remote State

### Overview

This guide covers:

- Prerequisites and Azure CLI setup
- Creating a Storage Account for Terraform remote state
- Writing Terraform configuration for network infrastructure
- Writing Terraform configuration for virtual machines
- Initialising and applying the configuration

All resources, including the remote state backend, live in the same Azure subscription.

In Azure portal, create a new cloud shell using the cloud shell icon next to the search bar

Go to portal.azure.com → Azure Active Directory → Properties
Scroll to Access management for Azure resources
Toggle "Can manage access to all Azure subscriptions and management groups in this directory" → Yes → Save

Set the default subscription for the account.

Create the tf state resource group and storage account.

```
$subId = "b6485ebb-d9e0-47b8-8102-bd91d0972e6c"
$customerAbbrev = "isc"
$resourceGroup = "$customerAbbrev-terraform-state"
$location = "australiaeast"
$storageAccount = "tfstate-293849dub87"
$containerName = "tfstate"

Update-AzConfig -DefaultSubscriptionForLogin $subId

Get-AzSubscription


# Create a dedicated resource group for state
az group create --name $resourceGroup --location $location

# Create the storage account
az storage account create --subscription $subId --name $storageAccount --resource-group $resourceGroup --location $location --sku Standard_LRS --kind StorageV2 --min-tls-version TLS1_2 --allow-blob-public-access false

# Create the blob container
az storage container create --name $containerName --account-name $storageAccount
```

Create new app registration for running the terraform ueries
Give it access to the storage account as "Storage Account Contributor". At this point you should be able to create a terraform repository and run `terraform init`.

You also need to ensure that the app registration (service pricipal) is added as Contributor to the Subscription so it can create things as per the below configuration.

### Adhoc commands

az role assignment list --assignee "$(az ad signed-in-user show --query id -o tsv)" --output table

az role assignment create --assignee "syntacks-ga@islamicschoolofcanberra.onmicrosoft.com" --role "Contributor" --scope "/subscriptions/b6485ebb-d9e0-47b8-8102-bd91d0972e6c"

az storage container-rm update --storage-account $storageAccount --name $containerName --enable-vlw


## Step 3 — Project Structure
 
Create the following file layout:
 
```
terraform/
├── backend.tf          # Remote state configuration
├── providers.tf        # Azure provider
├── variables.tf        # Input variables
├── terraform.tfvars    # Your variable values (do not commit secrets)
├── network.tf          # VNet, subnets, NSGs
├── compute.tf          # Virtual machines
└── outputs.tf          # Useful outputs
```
 
---
 
## Step 4 — Terraform Files
 
### `backend.tf`
 
Replace `<STORAGE_ACCOUNT_NAME>` with the name printed in Step 2.
 
```hcl
terraform {
  required_version = ">= 1.5"
 
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
 
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "<STORAGE_ACCOUNT_NAME>"
    container_name       = "tfstate"
    key                  = "infra/terraform.tfstate"
  }
}
```
 
---
 
### `providers.tf`
 
```hcl
provider "azurerm" {
  features {}
}
```
 
---
 
### `variables.tf`
 
```hcl
variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "australiaeast"
}
 
variable "environment" {
  description = "Environment tag (e.g. dev, staging, prod)"
  type        = string
  default     = "dev"
}
 
variable "resource_group_name" {
  description = "Name of the main resource group"
  type        = string
  default     = "rg-infra"
}
 
variable "vnet_address_space" {
  description = "Address space for the virtual network"
  type        = string
  default     = "10.0.0.0/16"
}
 
variable "subnet_address_prefix" {
  description = "Address prefix for the main subnet"
  type        = string
  default     = "10.0.1.0/24"
}
 
variable "vm_count" {
  description = "Number of virtual machines to create"
  type        = number
  default     = 2
}
 
variable "vm_size" {
  description = "Azure VM size"
  type        = string
  default     = "Standard_B2s"
}
 
variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
  default     = "azureuser"
}
 
variable "admin_password" {
  description = "Admin password for VMs — store securely, do not commit"
  type        = string
  sensitive   = true
}
```
 
---
 
### `terraform.tfvars`
 
```hcl
location            = "australiaeast"
environment         = "dev"
resource_group_name = "rg-infra"
vm_count            = 2
vm_size             = "Standard_B2s"
admin_username      = "azureuser"
admin_password      = "ReplaceMe!2025"   # Use a strong password or Key Vault reference
```
 
> **Security note:** Add `terraform.tfvars` to `.gitignore` to avoid committing passwords.
 
---
 
### `network.tf`
 
```hcl
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
 
  tags = {
    environment = var.environment
    managed_by  = "terraform"
  }
}
 
resource "azurerm_virtual_network" "main" {
  name                = "vnet-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = [var.vnet_address_space]
 
  tags = {
    environment = var.environment
  }
}
 
resource "azurerm_subnet" "main" {
  name                 = "snet-servers"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_address_prefix]
}
 
resource "azurerm_network_security_group" "main" {
  name                = "nsg-servers-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
 
  # Allow SSH from a specific IP — replace with your IP or remove for no SSH access
  security_rule {
    name                       = "allow-ssh"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "YOUR_PUBLIC_IP/32"  # Replace or use "VirtualNetwork"
    destination_address_prefix = "*"
  }
 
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
 
  tags = {
    environment = var.environment
  }
}
 
resource "azurerm_subnet_network_security_group_association" "main" {
  subnet_id                 = azurerm_subnet.main.id
  network_security_group_id = azurerm_network_security_group.main.id
}
```
 
---
 
### `compute.tf`
 
```hcl
resource "azurerm_network_interface" "main" {
  count               = var.vm_count
  name                = "nic-server-${count.index + 1}-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
 
  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
  }
 
  tags = {
    environment = var.environment
  }
}
 
resource "azurerm_linux_virtual_machine" "main" {
  count               = var.vm_count
  name                = "vm-server-${count.index + 1}-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password
 
  # Disable SSH key auth if using password — set to true and add ssh_key block for key-based auth
  disable_password_authentication = false
 
  network_interface_ids = [
    azurerm_network_interface.main[count.index].id
  ]
 
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 64
  }
 
  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
 
  tags = {
    environment = var.environment
    role        = "server"
  }
}
```
 
---
 
### `outputs.tf`
 
```hcl
output "resource_group_name" {
  value = azurerm_resource_group.main.name
}
 
output "vnet_id" {
  value = azurerm_virtual_network.main.id
}
 
output "vm_private_ips" {
  description = "Private IP addresses of all VMs"
  value       = azurerm_network_interface.main[*].private_ip_address
}
 
output "vm_names" {
  description = "Names of all VMs"
  value       = azurerm_linux_virtual_machine.main[*].name
}
```
 
---
 
## Step 5 — Initialise and Apply
 
```bash
cd terraform/
 
# Initialise — downloads provider and connects to remote state
terraform init
 
# Preview what will be created
terraform plan
 
# Apply the configuration
terraform apply
```
 
Type `yes` when prompted. Terraform will:
- Create the resource group
- Create the VNet, subnet, and NSG
- Create the network interfaces
- Create the VMs
- Store all state in the Azure Storage Account from Step 2
---
 
## Step 6 — Verify State is Remote
 
```bash
# Confirm state is stored in Azure Blob Storage, not locally
terraform state list
```
 
You can also verify in the Azure portal — navigate to your Storage Account → Containers → `tfstate` and you should see `infra/terraform.tfstate`.
 
---
 
## Common Commands
 
| Command | Purpose |
|---|---|
| `terraform init` | Initialise, download providers, connect backend |
| `terraform plan` | Preview changes without applying |
| `terraform apply` | Create / update infrastructure |
| `terraform destroy` | Tear down all managed resources |
| `terraform state list` | List all resources in state |
| `terraform output` | Show output values |
 
---
 
## Next Steps & Recommendations
 
- **SSH keys instead of passwords** — replace `admin_password` with an `admin_ssh_key` block for better security.
- **Azure Key Vault** — store secrets and reference them in Terraform using the `azurerm_key_vault_secret` data source.
- **Workspaces** — use `terraform workspace` to manage multiple environments (dev/staging/prod) from one config.
- **CI/CD** — integrate `terraform plan` / `terraform apply` into Azure DevOps or GitHub Actions pipelines.
- **State locking** — Azure Blob Storage provides automatic state locking via leases, so concurrent runs are safe by default.
