# Automation account

Creates an Azure Automation account with a managed identity, its runbooks and their schedules,
optional hybrid worker groups and private endpoints, and diagnostics to Log Analytics.

## Example

```hcl
module "automation_account" {
  source = "../../modules/automation_account"

  name                       = "example-automation"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = module.log_analytics.id

  runbooks = {
    Remove-StaleSnapshots = {
      runbook_type = "PowerShell72"
      content      = file("${path.module}/runbooks/Remove-StaleSnapshots.ps1")
      schedules    = { weekly = { frequency = "Week", week_days = ["Monday"] } }
    }
  }
}
```

## Changed from the legacy module

* Merges `automation_environment` (account) and `runbook` (one runbook per call); runbooks are a
  map, and `monthly_occurrence` schedules are now supported.
* The account has a managed identity (grant the `principal_id` output the roles the runbooks
  need). Key-based authentication and public network access are off by default, with
  `private_endpoints` for `Webhook` and `DSCAndHybridWorker`.
* Not carried over: the hybrid worker scale set and its first-boot script. They used the Log
  Analytics agent (retired by Azure in August 2024), the account's registration key and an
  out-of-support OS image. Create groups with `hybrid_worker_group_names` and join VMs with the
  Hybrid Worker VM extension, which signs in with the VM's managed identity.
* Not carried over: the dedicated workspace, linked service and `AzureAutomation` solution,
  which only agent-based workers needed. Pass any workspace ID instead.
* The DSC registration keys are no longer outputs. Verbose runbook logging defaults to off.
