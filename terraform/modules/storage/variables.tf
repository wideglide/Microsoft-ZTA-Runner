variable "create_account" {
  type = bool
}

variable "create_container" {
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

variable "account_tier" {
  type = string
}

variable "account_replication_type" {
  type = string
}

variable "account_kind" {
  type = string
}

variable "access_tier" {
  type = string
}

variable "container_name" {
  type = string
}

variable "principal_id" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
