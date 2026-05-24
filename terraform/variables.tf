variable "workload_name" {
  description = "Short workload identifier used in generated names."
  type        = string
  default     = "zta"
}

variable "environment" {
  description = "Deployment environment name such as dev, test, or prod."
  type        = string
  default     = "prod"
}

variable "location" {
  description = "Azure region for the deployment."
  type        = string
  default     = "eastus2"
}

variable "instance" {
  description = "Instance discriminator for environments that need multiple copies."
  type        = string
  default     = "001"
}

variable "prefix_override" {
  description = "Optional override for the generated naming prefix."
  type        = string
  default     = null
}

variable "tags" {
  description = "Common tags applied to supported Azure resources."
  type        = map(string)
  default     = {}
}

variable "azure_reader_scope" {
  description = "Azure scope granted to the Zero Trust Assessment application for Reader access. Defaults to the current subscription."
  type        = string
  default     = null
}

variable "resource_group" {
  description = "Controls whether the resource group is created or an existing one is used."
  type = object({
    create = optional(bool, true)
    name   = optional(string)
  })
  default = {}
}

variable "managed_identity" {
  description = "Controls whether the runner user-assigned managed identity is created or an existing one is used."
  type = object({
    create                       = optional(bool, true)
    name                         = optional(string)
    existing_name                = optional(string)
    existing_resource_group_name = optional(string)
  })
  default = {}
}

variable "key_vault" {
  description = "Controls whether the Key Vault is created or an existing one is used."
  type = object({
    create                       = optional(bool, true)
    name                         = optional(string)
    existing_name                = optional(string)
    existing_resource_group_name = optional(string)
    sku_name                     = optional(string, "standard")
    soft_delete_retention_days   = optional(number, 14)
    certificate_name             = optional(string)
  })
  default = {}
}

variable "storage" {
  description = "Controls whether the results storage account and blob container are created or an existing account is reused."
  type = object({
    create_account               = optional(bool, true)
    name                         = optional(string)
    existing_name                = optional(string)
    existing_resource_group_name = optional(string)
    account_tier                 = optional(string, "Standard")
    account_replication_type     = optional(string, "LRS")
    account_kind                 = optional(string, "StorageV2")
    access_tier                  = optional(string, "Hot")
    create_container             = optional(bool, true)
    results_container_name       = optional(string)
  })
  default = {}
}

variable "registry" {
  description = "Controls whether Azure Container Registry is created or an existing registry is reused."
  type = object({
    create                       = optional(bool, true)
    name                         = optional(string)
    existing_name                = optional(string)
    existing_resource_group_name = optional(string)
    sku                          = optional(string, "Basic")
    repository_name              = optional(string, "zerotrustassessment-runner")
  })
  default = {}
}

variable "app_registration" {
  description = "Controls whether the Entra app registration is created or wired to an existing app and service principal."
  type = object({
    create                               = optional(bool, true)
    display_name                         = optional(string)
    existing_client_id                   = optional(string)
    existing_application_object_id       = optional(string)
    existing_service_principal_object_id = optional(string)
    create_certificate                   = optional(bool, true)
    certificate_name                     = optional(string)
    certificate_subject                  = optional(string)
    graph_application_role_names = optional(set(string), [
      "Agreement.Read.All",
      "AuditLog.Read.All",
      "CrossTenantInformation.ReadBasic.All",
      "CustomSecAttributeAssignment.Read.All",
      "DeviceManagementApps.Read.All",
      "DeviceManagementConfiguration.Read.All",
      "DeviceManagementManagedDevices.Read.All",
      "DeviceManagementRBAC.Read.All",
      "DeviceManagementServiceConfig.Read.All",
      "Directory.Read.All",
      "DirectoryRecommendations.Read.All",
      "EntitlementManagement.Read.All",
      "IdentityRiskEvent.Read.All",
      "IdentityRiskyServicePrincipal.Read.All",
      "IdentityRiskyUser.Read.All",
      "NetworkAccess.Read.All",
      "Policy.Read.All",
      "Policy.Read.ConditionalAccess",
      "Policy.Read.PermissionGrant",
      "PrivilegedAccess.Read.AzureAD",
      "PrivilegedEligibilitySchedule.Read.AzureADGroup",
      "Reports.Read.All",
      "RoleAssignmentSchedule.Read.Directory",
      "RoleEligibilitySchedule.Read.Directory",
      "RoleManagement.Read.All",
      "User.Read.All",
      "UserAuthenticationMethod.Read.All",
    ])
    resource_application_role_names = optional(map(set(string)), {
      Office365ExchangeOnline   = ["Exchange.ManageAsApp"]
      RightsManagementServices  = ["Application.Read.All"]
      Office365SharePointOnline = ["Sites.Read.All"]
    })
    owners = optional(set(string), [])
  })
  default = {}
}

variable "container_group" {
  description = "Runtime settings for the Azure Container Instance runner."
  type = object({
    name                         = optional(string)
    cpu                          = optional(number, 2)
    memory                       = optional(number, 8)
    os_type                      = optional(string, "Windows")
    restart_policy               = optional(string, "Never")
    ip_address_type              = optional(string, "None")
    dns_name_label               = optional(string)
    image_tag                    = optional(string, "latest")
    pillar                       = optional(string, "Identity")
    days                         = optional(number, 30)
    environment_variables        = optional(map(string), {})
    secure_environment_variables = optional(map(string), {})
  })
  default = {}
}
