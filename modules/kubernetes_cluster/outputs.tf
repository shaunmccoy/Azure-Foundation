output "id" {
  description = "AKS cluster resource ID. Scope for Azure RBAC role assignments and extra node pools."
  value       = azurerm_kubernetes_cluster.this.id
}

output "name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.this.name
}

output "fqdn" {
  description = "API server FQDN: private_fqdn for a private cluster, otherwise the public one."
  value       = var.private_cluster_enabled ? azurerm_kubernetes_cluster.this.private_fqdn : azurerm_kubernetes_cluster.this.fqdn
}

output "node_resource_group" {
  description = "Resource group AKS created for the nodes, load balancers and disks."
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL, for federated credentials of workload identities."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "principal_id" {
  description = "Object ID of the control plane's system-assigned identity, or null when a user-assigned identity is used."
  value       = var.user_assigned_identity_id == null ? azurerm_kubernetes_cluster.this.identity[0].principal_id : null
}

output "kubelet_identity" {
  description = "Identity the kubelets use to pull images ({ client_id, object_id, user_assigned_identity_id }). Grant its object_id AcrPull on the container registry."
  value = one([
    for k in azurerm_kubernetes_cluster.this.kubelet_identity : {
      client_id                 = k.client_id
      object_id                 = k.object_id
      user_assigned_identity_id = k.user_assigned_identity_id
    }
  ])
}

output "key_vault_secrets_provider_identity" {
  description = "Identity of the Key Vault Secrets Store CSI driver ({ client_id, object_id }), or null when the add-on is off."
  value = one([
    for p in azurerm_kubernetes_cluster.this.key_vault_secrets_provider : {
      client_id = p.secret_identity[0].client_id
      object_id = p.secret_identity[0].object_id
    }
  ])
}
