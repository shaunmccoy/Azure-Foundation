output "site_url" {
  description = "Public URL of the site through the Application Gateway."
  value       = "http://${module.public_ip.ip_address}/"
}

output "storage_web_host" {
  description = "Private static website host name the gateway forwards to."
  value       = module.site.primary_web_host
}
