output "account_id" {
  value = local.account_id
}

output "account_name" {
  value = local.account_name
}

output "container_name" {
  value = var.container_name
}

output "container_url" {
  value = "${local.primary_blob_endpoint}${var.container_name}"
}
