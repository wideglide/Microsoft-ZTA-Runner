resource "azurerm_storage_account" "this" {
  count = var.create_account ? 1 : 0

  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = var.account_tier
  account_replication_type        = var.account_replication_type
  account_kind                    = var.account_kind
  access_tier                     = var.access_tier
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = var.tags
}

data "azurerm_storage_account" "existing" {
  count = var.create_account ? 0 : 1

  name                = var.existing_name
  resource_group_name = var.existing_resource_group_name
}

locals {
  account_id            = var.create_account ? azurerm_storage_account.this[0].id : data.azurerm_storage_account.existing[0].id
  account_name          = var.create_account ? azurerm_storage_account.this[0].name : data.azurerm_storage_account.existing[0].name
  primary_blob_endpoint = var.create_account ? azurerm_storage_account.this[0].primary_blob_endpoint : data.azurerm_storage_account.existing[0].primary_blob_endpoint
}

resource "azurerm_storage_container" "results" {
  count = var.create_container ? 1 : 0

  name                  = var.container_name
  storage_account_id    = local.account_id
  container_access_type = "private"
}

resource "azurerm_role_assignment" "runner_blob_contributor" {
  scope                = local.account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.principal_id
}
