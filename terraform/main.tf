data "azurerm_client_config" "current" {}

module "naming" {
  source = "./modules/naming"

  workload_name   = var.workload_name
  environment     = var.environment
  location        = var.location
  instance        = var.instance
  prefix_override = var.prefix_override
}

resource "azurerm_resource_group" "this" {
  count = local.resource_group_create ? 1 : 0

  name     = local.resource_group_name
  location = var.location
  tags     = local.common_tags
}

data "azurerm_resource_group" "existing" {
  count = local.resource_group_create ? 0 : 1

  name = local.resource_group_name
}

locals {
  resource_group_name_resolved = local.resource_group_create ? azurerm_resource_group.this[0].name : data.azurerm_resource_group.existing[0].name
  location_resolved            = local.resource_group_create ? azurerm_resource_group.this[0].location : data.azurerm_resource_group.existing[0].location
}

module "identity" {
  source = "./modules/identity"

  create                       = local.managed_identity_create
  name                         = local.managed_identity_name
  location                     = local.location_resolved
  resource_group_name          = local.resource_group_name_resolved
  existing_name                = coalesce(try(var.managed_identity.existing_name, null), local.managed_identity_name)
  existing_resource_group_name = coalesce(try(var.managed_identity.existing_resource_group_name, null), local.resource_group_name_resolved)
  tags                         = local.common_tags
}

module "key_vault" {
  source = "./modules/key_vault"

  create                       = local.key_vault_create
  name                         = local.key_vault_name
  location                     = local.location_resolved
  resource_group_name          = local.resource_group_name_resolved
  existing_name                = coalesce(try(var.key_vault.existing_name, null), local.key_vault_name)
  existing_resource_group_name = coalesce(try(var.key_vault.existing_resource_group_name, null), local.resource_group_name_resolved)
  tenant_id                    = data.azurerm_client_config.current.tenant_id
  sku_name                     = try(var.key_vault.sku_name, "standard")
  soft_delete_retention_days   = try(var.key_vault.soft_delete_retention_days, 14)
  runner_principal_id          = module.identity.principal_id
  tags                         = local.common_tags
}

module "storage" {
  source = "./modules/storage"

  create_account               = local.storage_account_create
  create_container             = local.storage_container_create
  name                         = local.storage_account_name
  location                     = local.location_resolved
  resource_group_name          = local.resource_group_name_resolved
  existing_name                = coalesce(try(var.storage.existing_name, null), local.storage_account_name)
  existing_resource_group_name = coalesce(try(var.storage.existing_resource_group_name, null), local.resource_group_name_resolved)
  account_tier                 = try(var.storage.account_tier, "Standard")
  account_replication_type     = try(var.storage.account_replication_type, "LRS")
  account_kind                 = try(var.storage.account_kind, "StorageV2")
  access_tier                  = try(var.storage.access_tier, "Hot")
  container_name               = local.results_container_name
  principal_id                 = module.identity.principal_id
  tags                         = local.common_tags
}

module "registry" {
  source = "./modules/registry"

  create                       = local.registry_create
  name                         = local.registry_name
  location                     = local.location_resolved
  resource_group_name          = local.resource_group_name_resolved
  existing_name                = coalesce(try(var.registry.existing_name, null), local.registry_name)
  existing_resource_group_name = coalesce(try(var.registry.existing_resource_group_name, null), local.resource_group_name_resolved)
  sku                          = try(var.registry.sku, "Basic")
  principal_id                 = module.identity.principal_id
  tags                         = local.common_tags
}

module "app_registration" {
  source = "./modules/app_registration"

  create                               = local.app_registration_create
  display_name                         = local.app_display_name
  existing_client_id                   = try(var.app_registration.existing_client_id, null)
  existing_application_object_id       = try(var.app_registration.existing_application_object_id, null)
  existing_service_principal_object_id = try(var.app_registration.existing_service_principal_object_id, null)
  create_certificate                   = local.app_certificate_create
  certificate_name                     = local.certificate_name
  certificate_subject                  = coalesce(try(var.app_registration.certificate_subject, null), "CN=${local.app_display_name}")
  key_vault_id                         = module.key_vault.id
  graph_application_role_names         = try(var.app_registration.graph_application_role_names, [])
  resource_application_role_names      = try(var.app_registration.resource_application_role_names, {})
  owners                               = try(var.app_registration.owners, [])
}

resource "azurerm_role_assignment" "assessment_reader" {
  scope                = local.azure_reader_scope
  role_definition_name = "Reader"
  principal_id         = module.app_registration.service_principal_object_id
}

module "container_group" {
  source = "./modules/container_group"

  name                      = local.container_group_name
  location                  = local.location_resolved
  resource_group_name       = local.resource_group_name_resolved
  image                     = "${module.registry.login_server}/${local.image_repository}:${try(var.container_group.image_tag, "latest")}"
  registry_login_server     = module.registry.login_server
  user_assigned_identity_id = module.identity.id
  cpu                       = try(var.container_group.cpu, 2)
  memory                    = try(var.container_group.memory, 8)
  os_type                   = try(var.container_group.os_type, "Windows")
  restart_policy            = try(var.container_group.restart_policy, "Never")
  ip_address_type           = try(var.container_group.ip_address_type, "None")
  dns_name_label            = try(var.container_group.dns_name_label, null)
  environment_variables = merge({
    CI                                   = "true"
    AZURE_TENANT_ID                      = data.azurerm_client_config.current.tenant_id
    AZURE_CLIENT_ID                      = module.app_registration.client_id
    RUNNER_MANAGED_IDENTITY_PRINCIPAL_ID = module.identity.principal_id
    CERTIFICATE_VAULT_NAME               = module.key_vault.name
    CERTIFICATE_SECRET_NAME              = local.certificate_name
    RESULTS_STORAGE_ACCOUNT_NAME         = module.storage.account_name
    RESULTS_STORAGE_CONTAINER_NAME       = module.storage.container_name
    ZTA_PILLAR                           = try(var.container_group.pillar, "Identity")
    ZTA_DAYS                             = tostring(try(var.container_group.days, 30))
    ZTA_SUPPORTED_CONFIG_PATH            = "C:\\app\\assessment-config\\supported-assessment.json"
  }, try(var.container_group.environment_variables, {}))
  secure_environment_variables = try(var.container_group.secure_environment_variables, {})
  tags                         = local.common_tags
}
