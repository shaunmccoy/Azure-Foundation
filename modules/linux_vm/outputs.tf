output "id" {
  description = "Virtual machine resource ID."
  value       = azurerm_linux_virtual_machine.this.id
}

output "name" {
  description = "Virtual machine name."
  value       = azurerm_linux_virtual_machine.this.name
}

output "private_ip_address" {
  description = "Primary private IP address."
  value       = azurerm_network_interface.this.private_ip_address
}

output "network_interface_id" {
  description = "Network interface ID, for load balancer pool or security group associations."
  value       = azurerm_network_interface.this.id
}

output "ip_configuration_name" {
  description = "Name of the NIC's IP configuration, needed for load balancer pool associations."
  value       = "internal"
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity, or null when there is none."
  value       = try(azurerm_linux_virtual_machine.this.identity[0].principal_id, null)
}

output "data_disk_ids" {
  description = "Map of data disk key to managed disk ID."
  value       = { for key, disk in azurerm_managed_disk.data : key => disk.id }
}
