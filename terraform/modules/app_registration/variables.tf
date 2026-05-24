variable "create" {
  type = bool
}

variable "display_name" {
  type = string
}

variable "existing_client_id" {
  type    = string
  default = null
}

variable "existing_application_object_id" {
  type    = string
  default = null
}

variable "existing_service_principal_object_id" {
  type    = string
  default = null
}

variable "create_certificate" {
  type = bool
}

variable "certificate_name" {
  type = string
}

variable "certificate_subject" {
  type = string
}

variable "key_vault_id" {
  type = string
}

variable "graph_application_role_names" {
  type = set(string)
}

variable "resource_application_role_names" {
  type = map(set(string))
}

variable "owners" {
  type    = set(string)
  default = []
}
