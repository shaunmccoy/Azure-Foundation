# Resource group

Creates one resource group with the caller's tags, optional Azure RBAC role assignments and an
optional management lock.

## Example

```hcl
module "resource_group" {
  source = "../../modules/resource_group"

  name     = "${local.prefix}-APP-RG"
  location = "centralus"
  tags     = local.common_tags

  role_assignments = {
    app_team = {
      principal_id         = "00000000-0000-0000-0000-000000000011"
      role_definition_name = "Contributor"
      principal_type       = "Group"
    }
  }
}
```

## Changed from the legacy module

* Merges `resource_group` and `resource_group_commontags` into one module.
* The name is an input. The legacy module built it from business unit, region code, application
  acronym, environment code and a counter; that convention now lives in the calling
  configuration (`local.prefix` in `configs/`), so the module carries no organisation-specific
  lookup tables.
* Tags come only from `tags`. The fixed `TLA` / `CostCenter` / `BusinessUnit` keys and the unused
  `Owner` and `Geo` inputs are gone.
* New: `role_assignments` (access granted at group scope with Entra ID principals) and
  `lock_level`. The lock is off by default because it also blocks Terraform from replacing
  resources inside the group.
* Outputs `id`, `name` and `location`.
