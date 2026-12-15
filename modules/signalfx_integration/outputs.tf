output "id" {
  description = "ID of the integration in Splunk Observability Cloud."
  value       = signalfx_azure_integration.this.id
}

output "name" {
  description = "Name of the integration."
  value       = signalfx_azure_integration.this.name
}
