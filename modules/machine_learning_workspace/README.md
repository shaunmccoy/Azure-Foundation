# Machine Learning workspace

Creates an Azure Machine Learning workspace on an existing storage account and Key Vault, with
a workspace-based Application Insights component, a managed virtual network for compute, an
optional private endpoint and diagnostics to Log Analytics.

## Example

```hcl
module "machine_learning" {
  source = "../../modules/machine_learning_workspace"

  name                       = "example-mlw"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  storage_account_id         = module.ml_storage.id
  key_vault_id               = module.ml_key_vault.id
  container_registry_id      = var.container_registry_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_endpoint = {
    subnet_id            = var.private_endpoint_subnet_id
    private_dns_zone_ids = [var.azureml_api_dns_zone_id, var.azureml_notebooks_dns_zone_id]
  }
}
```

## Changed from the legacy module

* Uses the native `azurerm_machine_learning_workspace` resource; the ARM template, its parameter file and `deployment_name` are gone.
* The module no longer creates the storage account, Key Vault and container registry or their private endpoints. Create them with `modules/storage_account` and `modules/key_vault_private` (and a Premium registry) and pass their IDs; they are private from the start, so the two-pass `secure_dependent_resources` switch and the manual DNS step are gone.
* Compute runs in the workspace's managed virtual network instead of a caller subnet with service endpoints; `vnet_name`, `vnet_rg_name` and `subnet_name` are replaced by `private_endpoint.subnet_id`.
* The workspace reaches storage with its managed identity (`storage_account_access_type = "Identity"`), so shared keys can stay disabled. Users then need Storage Blob Data roles of their own.
* Application Insights is workspace-based; the `Basic`/`Enterprise` SKU input is gone (Azure retired the Enterprise edition).
* Public network access is off by default; diagnostics use the `allLogs` category group.
