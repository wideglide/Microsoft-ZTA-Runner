variable "name" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "image" {
  type = string
}

variable "registry_login_server" {
  type = string
}

variable "user_assigned_identity_id" {
  type = string
}

variable "cpu" {
  type = number
}

variable "memory" {
  type = number
}

variable "os_type" {
  type = string
}

variable "restart_policy" {
  type = string
}

variable "ip_address_type" {
  type = string
}

variable "dns_name_label" {
  type    = string
  default = null
}

variable "environment_variables" {
  type    = map(string)
  default = {}
}

variable "secure_environment_variables" {
  type    = map(string)
  default = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}
