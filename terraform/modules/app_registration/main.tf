data "azuread_client_config" "current" {}

data "azuread_application_published_app_ids" "well_known" {}

resource "azuread_service_principal" "msgraph" {
  client_id    = data.azuread_application_published_app_ids.well_known.result["MicrosoftGraph"]
  use_existing = true
}

resource "azuread_service_principal" "resource_apis" {
  for_each = var.create ? local.non_graph_application_role_names : {}

  client_id    = data.azuread_application_published_app_ids.well_known.result[each.key]
  use_existing = true
}

locals {
  owner_ids = length(var.owners) > 0 ? var.owners : toset([data.azuread_client_config.current.object_id])
  non_graph_application_role_names = {
    for api_name, role_names in var.resource_application_role_names : api_name => toset(role_names)
    if length(role_names) > 0
  }
}

resource "azuread_application" "this" {
  count = var.create ? 1 : 0

  display_name = var.display_name
  owners       = local.owner_ids

  lifecycle {
    ignore_changes = [required_resource_access]
  }
}

resource "azuread_service_principal" "this" {
  count = var.create ? 1 : 0

  client_id                    = azuread_application.this[0].client_id
  app_role_assignment_required = false
  owners                       = local.owner_ids
}

resource "azuread_application_api_access" "msgraph" {
  count = var.create ? 1 : 0

  application_id = azuread_application.this[0].id
  api_client_id  = data.azuread_application_published_app_ids.well_known.result["MicrosoftGraph"]
  role_ids       = [for role_name in var.graph_application_role_names : azuread_service_principal.msgraph.app_role_ids[role_name]]
}

resource "azuread_application_api_access" "resource_apis" {
  for_each = var.create ? local.non_graph_application_role_names : {}

  application_id = azuread_application.this[0].id
  api_client_id  = data.azuread_application_published_app_ids.well_known.result[each.key]
  role_ids       = [for role_name in each.value : azuread_service_principal.resource_apis[each.key].app_role_ids[role_name]]
}

resource "azurerm_key_vault_certificate" "this" {
  count = var.create && var.create_certificate ? 1 : 0

  name         = var.certificate_name
  key_vault_id = var.key_vault_id

  certificate_policy {
    issuer_parameters {
      name = "Self"
    }

    key_properties {
      exportable = true
      key_size   = 2048
      key_type   = "RSA"
      reuse_key  = true
    }

    secret_properties {
      content_type = "application/x-pkcs12"
    }

    x509_certificate_properties {
      extended_key_usage = ["1.3.6.1.5.5.7.3.2"]
      key_usage = [
        "dataEncipherment",
        "digitalSignature",
        "keyEncipherment"
      ]

      subject            = var.certificate_subject
      validity_in_months = 12
    }
  }
}

resource "azuread_application_certificate" "this" {
  count = var.create && var.create_certificate ? 1 : 0

  application_id = azuread_application.this[0].id
  type           = "AsymmetricX509Cert"
  encoding       = "hex"
  value          = azurerm_key_vault_certificate.this[0].certificate_data
  start_date     = azurerm_key_vault_certificate.this[0].certificate_attribute[0].not_before
  end_date       = azurerm_key_vault_certificate.this[0].certificate_attribute[0].expires
}

locals {
  client_id                   = var.create ? azuread_application.this[0].client_id : var.existing_client_id
  application_object_id       = var.create ? azuread_application.this[0].object_id : var.existing_application_object_id
  service_principal_object_id = var.create ? azuread_service_principal.this[0].object_id : var.existing_service_principal_object_id
  certificate_name            = var.certificate_name
}
