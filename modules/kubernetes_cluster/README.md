# kubernetes_cluster

Creates a private AKS cluster in an existing subnet: managed identity, Entra ID sign-in with Azure
RBAC (no local accounts), Azure CNI Overlay with Cilium, a zone-spread autoscaling system pool,
workload identity, automatic upgrades in a maintenance window and control-plane logs.

```hcl
module "aks" {
  source = "../../modules/kubernetes_cluster"

  name                       = "EXAMPLE-AKS"
  resource_group_name        = azurerm_resource_group.aks.name
  location                   = "centralus"
  subnet_id                  = var.aks_subnet_id
  user_assigned_identity_id  = var.aks_identity_id
  admin_group_object_ids     = [var.cluster_admins_group_id]
  log_analytics_workspace_id = var.log_analytics_workspace_id

  default_node_pool = { vm_size = "Standard_D4ds_v5" }
  network           = { outbound_type = "userDefinedRouting" }
}
```

Get credentials with `az aks get-credentials` and `kubelogin`; the module outputs no kubeconfig.
Add user node pools with `azurerm_kubernetes_cluster_node_pool` on the `id` output.

## Changed from the legacy module

- Replaces `kubernetes_service`. The service principal (`client_app_id`/`client_app_secret`) and
  the legacy Entra server app inputs are gone; the cluster uses a managed identity.
- Local accounts are disabled, so the `kube_config` and `client_certificate` outputs are gone.
- kubenet (retiring in March 2028) is replaced by Azure CNI Overlay; `docker_bridge_cidr` no
  longer exists. The `network_profile_*` inputs became the `network` object.
- The node subnet is passed as `subnet_id`; the SSH key is optional and passed as text, not a path.
- Node pool sizes were hard-coded (2-15 nodes, no zones); they are now `default_node_pool`
  inputs, across three zones. The hand-set autoscaler profile equalled the AKS defaults and is gone.
- `sku_tier` "Paid" is now "Standard" and is the default. The unused Log Analytics inputs are
  replaced by `log_analytics_workspace_id`, which receives control-plane and Defender data.
