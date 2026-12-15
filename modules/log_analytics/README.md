# Log Analytics workspace

Creates a Log Analytics workspace with shared-key authentication off, optionally onboarded to
Microsoft Sentinel, with any gallery solutions you list.

## Example

```hcl
module "log_analytics" {
  source = "../../modules/log_analytics"

  name                = "example-logs"
  resource_group_name = "example-rg"
  location            = "centralus"
  retention_in_days   = 365
  tags                = local.common_tags

  solutions = {
    SQLVulnerabilityAssessment = { product = "OMSGallery/SQLVulnerabilityAssessment" }
  }
}
```

## Changed from the legacy module

* Replaces the legacy `loganalytics_workspace` module. `sku` and `retention_in_days` now have
  defaults (`PerGB2018`, 365 days) and are validated: only `PerGB2018` and `CapacityReservation`
  can be chosen, because Azure no longer offers the older tiers for new workspaces, and
  retention is 30-730 days.
* Shared keys are disabled; agents and applications authenticate with Entra ID. The keys were
  never outputs and still are not.
* `solution_config` is `solutions`; `publisher` defaults to `Microsoft`. Most gallery solutions
  have been superseded, so the default is none.
* `tags` is applied (the legacy module declared the variable but never used it).
* New: Sentinel onboarding (on by default), a daily ingestion cap, commitment tiers.
* Outputs `id`, `workspace_id`, `name` and `solution_ids`.
