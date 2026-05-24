output "id" {
  value = azurerm_container_group.this.id
}

output "name" {
  value = azurerm_container_group.this.name
}

output "fqdn" {
  value = azurerm_container_group.this.fqdn
}

output "image" {
  value = var.image
}