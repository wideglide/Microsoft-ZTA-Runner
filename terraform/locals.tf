locals {
  resource_group_create    = try(var.resource_group.create, true)
  managed_identity_create  = try(var.managed_identity.create, true)
  key_vault_create         = try(var.key_vault.create, true)
  storage_account_create   = try(var.storage.create_account, true)
  storage_container_create = try(var.storage.create_container, true)
  registry_create          = try(var.registry.create, true)
  app_registration_create  = try(var.app_registration.create, true)
  app_certificate_create   = try(var.app_registration.create_certificate, true)

  resource_group_name    = coalesce(try(var.resource_group.name, null), module.naming.resource_group_name)
  managed_identity_name  = coalesce(try(var.managed_identity.name, null), module.naming.managed_identity_name)
  key_vault_name         = coalesce(try(var.key_vault.name, null), module.naming.key_vault_name)
  storage_account_name   = coalesce(try(var.storage.name, null), module.naming.storage_account_name)
  registry_name          = coalesce(try(var.registry.name, null), module.naming.acr_name)
  results_container_name = coalesce(try(var.storage.results_container_name, null), module.naming.results_container_name)
  container_group_name   = coalesce(try(var.container_group.name, null), module.naming.container_group_name)
  certificate_name       = coalesce(try(var.key_vault.certificate_name, null), try(var.app_registration.certificate_name, null), module.naming.certificate_name)
  app_display_name       = coalesce(try(var.app_registration.display_name, null), module.naming.app_display_name)
  image_repository       = try(var.registry.repository_name, "zerotrustassessment-runner")
  azure_reader_scope     = coalesce(var.azure_reader_scope, "/subscriptions/${data.azurerm_client_config.current.subscription_id}")

  common_tags = merge({
    workload     = var.workload_name
    environment  = var.environment
    provisioner  = "terraform"
    architecture = "zta-aci-runner"
    repository   = "wideglide/Microsoft-ZTA-Runner"
  }, var.tags)
}
