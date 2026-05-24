variable "workload_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "location" {
  type = string
}

variable "instance" {
  type = string
}

variable "prefix_override" {
  type    = string
  default = null
}
