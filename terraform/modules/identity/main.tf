resource "azurerm_user_assigned_identity" "this" {
  count = var.create ? 1 : 0

  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

data "azurerm_user_assigned_identity" "existing" {
  count = var.create ? 0 : 1

  name                = var.existing_name
  resource_group_name = var.existing_resource_group_name
}

locals {
  id           = var.create ? azurerm_user_assigned_identity.this[0].id : data.azurerm_user_assigned_identity.existing[0].id
  name         = var.create ? azurerm_user_assigned_identity.this[0].name : data.azurerm_user_assigned_identity.existing[0].name
  client_id    = var.create ? azurerm_user_assigned_identity.this[0].client_id : data.azurerm_user_assigned_identity.existing[0].client_id
  principal_id = var.create ? azurerm_user_assigned_identity.this[0].principal_id : data.azurerm_user_assigned_identity.existing[0].principal_id
  tenant_id    = var.create ? azurerm_user_assigned_identity.this[0].tenant_id : data.azurerm_user_assigned_identity.existing[0].tenant_id
}
