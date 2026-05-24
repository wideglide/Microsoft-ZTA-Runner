variable "create" {
  type = bool
}

variable "name" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "existing_name" {
  type = string
}

variable "existing_resource_group_name" {
  type = string
}

variable "tenant_id" {
  type = string
}

variable "sku_name" {
  type = string
}

variable "soft_delete_retention_days" {
  type = number
}

variable "runner_principal_id" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
