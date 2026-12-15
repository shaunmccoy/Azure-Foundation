# Data factory

Creates an Azure Data Factory (V2) with a managed virtual network, an Azure integration runtime
inside it, optional Git integration, private endpoints and diagnostics to Log Analytics.

## Example

```hcl
module "data_factory" {
  source = "../../modules/data_factory"

  name                       = "example-adf"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_endpoints = {
    dataFactory = { subnet_id = var.private_endpoint_subnet_id, private_dns_zone_ids = [var.datafactory_dns_zone_id] }
    portal      = { subnet_id = var.private_endpoint_subnet_id, private_dns_zone_ids = [var.adf_portal_dns_zone_id] }
  }

  managed_private_endpoints = {
    lake = { target_resource_id = module.data_lake.id, subresource_name = "dfs" }
  }
}
```

## Changed from the legacy module

* Uses the native `azurerm_data_factory` resource; the ARM template deployment, its parameter file and the `deployment_name` and `subscription_id` inputs are gone. The factory ID is now a real resource attribute.
* The managed virtual network and its AutoResolve integration runtime are native resources; `managed_private_endpoints` is new.
* Private endpoints are a map (`dataFactory`, `portal`) and register in the private DNS zones you pass, replacing the manual DNS record step. The FQDN outputs are gone.
* Git integration is an object input (`azure_devops_repo` or `github_repo`) with no organisation default; the default branch is `main`.
* Diagnostics are always on, use the `allLogs` category group and write to resource-specific tables (`ADF*`) rather than `AzureDiagnostics`; update saved queries accordingly.
