data "azurerm_key_vault" "kv_synergetic" {
  name                 = "synergetic-keys"
  resource_group_name  = "isc-terraform-state"
}

data "azurerm_key_vault_secret" "sv_server_password" {
  name              = "server-admin-password"
  key_vault_id      = data.azurerm_key_vault.kv_synergetic.id
}