terraform {
  backend "azurerm" {
      resource_group_name  = "isc-terraform-state"
      storage_account_name = "tfstate293849dub87"
      container_name       = "synergetic"
      key                  = "terraform.tfstate"
  }
}