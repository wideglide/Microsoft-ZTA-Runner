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

variable "tags" {
  type    = map(string)
  default = {}
}
