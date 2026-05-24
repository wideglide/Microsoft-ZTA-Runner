resource "azurerm_container_group" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = var.os_type
  restart_policy      = var.restart_policy
  ip_address_type     = var.ip_address_type
  dns_name_label      = var.dns_name_label

  identity {
    type         = "UserAssigned"
    identity_ids = [var.user_assigned_identity_id]
  }

  image_registry_credential {
    server                    = var.registry_login_server
    user_assigned_identity_id = var.user_assigned_identity_id
  }

  container {
    name   = "runner"
    image  = var.image
    cpu    = var.cpu
    memory = var.memory

    commands = [
      "pwsh",
      "-NoLogo",
      "-File",
      "C:\\app\\entrypoint.ps1"
    ]

    environment_variables        = var.environment_variables
    secure_environment_variables = var.secure_environment_variables
  }

  tags = var.tags
}
