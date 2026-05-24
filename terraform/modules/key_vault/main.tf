resource "azurerm_key_vault" "this" {
  count = var.create ? 1 : 0

  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = var.tenant_id
  sku_name                      = var.sku_name
  soft_delete_retention_days    = var.soft_delete_retention_days
  purge_protection_enabled      = true
  public_network_access_enabled = true
  rbac_authorization_enabled    = true
  tags                          = var.tags
}

data "azurerm_key_vault" "existing" {
  count = var.create ? 0 : 1

  name                = var.existing_name
  resource_group_name = var.existing_resource_group_name
}

locals {
  id        = var.create ? azurerm_key_vault.this[0].id : data.azurerm_key_vault.existing[0].id
  name      = var.create ? azurerm_key_vault.this[0].name : data.azurerm_key_vault.existing[0].name
  vault_uri = var.create ? azurerm_key_vault.this[0].vault_uri : data.azurerm_key_vault.existing[0].vault_uri
}

resource "azurerm_role_assignment" "runner_secret_reader" {
  scope                = local.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.runner_principal_id
}
