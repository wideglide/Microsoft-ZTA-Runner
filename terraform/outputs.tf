output "resource_group_name" {
  description = "Resource group used by the deployment."
  value       = local.resource_group_name_resolved
}

output "managed_identity" {
  description = "Runner managed identity details."
  value = {
    id           = module.identity.id
    client_id    = module.identity.client_id
    principal_id = module.identity.principal_id
    name         = module.identity.name
  }
}

output "key_vault" {
  description = "Key Vault details used by the runner."
  value = {
    id   = module.key_vault.id
    name = module.key_vault.name
    uri  = module.key_vault.vault_uri
  }
}

output "storage" {
  description = "Results storage details."
  value = {
    account_name   = module.storage.account_name
    container_name = module.storage.container_name
    container_url  = module.storage.container_url
  }
}

output "registry" {
  description = "Azure Container Registry details."
  value = {
    id           = module.registry.id
    name         = module.registry.name
    login_server = module.registry.login_server
    repository   = local.image_repository
  }
}

output "assessment_application" {
  description = "Entra app registration used by Zero Trust Assessment."
  value = {
    client_id                   = module.app_registration.client_id
    application_object_id       = module.app_registration.application_object_id
    service_principal_object_id = module.app_registration.service_principal_object_id
    certificate_name            = module.app_registration.certificate_name
    admin_consent_url           = "https://login.microsoftonline.com/${data.azurerm_client_config.current.tenant_id}/adminconsent?client_id=${module.app_registration.client_id}"
  }
}

output "container_group" {
  description = "Azure Container Instance runner details."
  value = {
    id                = module.container_group.id
    name              = module.container_group.name
    fqdn              = module.container_group.fqdn
    ip_address_type   = try(var.container_group.ip_address_type, "None")
    image             = module.container_group.image
    results_container = module.storage.container_url
  }
}
