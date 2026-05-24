resource "azurerm_container_registry" "this" {
  count = var.create ? 1 : 0

  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  admin_enabled       = false
  tags                = var.tags
}

data "azurerm_container_registry" "existing" {
  count = var.create ? 0 : 1

  name                = var.existing_name
  resource_group_name = var.existing_resource_group_name
}

locals {
  id           = var.create ? azurerm_container_registry.this[0].id : data.azurerm_container_registry.existing[0].id
  name         = var.create ? azurerm_container_registry.this[0].name : data.azurerm_container_registry.existing[0].name
  login_server = var.create ? azurerm_container_registry.this[0].login_server : data.azurerm_container_registry.existing[0].login_server
}

resource "azurerm_role_assignment" "runner_acr_pull" {
  scope                = local.id
  role_definition_name = "AcrPull"
  principal_id         = var.principal_id
}
