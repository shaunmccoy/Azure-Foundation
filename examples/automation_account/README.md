# Automation account with a scheduled runbook

Deploys an Automation account with a managed identity, one PowerShell runbook
(`runbooks/Get-ResourceGroupSummary.ps1`) on a weekly and a monthly schedule, and a Log
Analytics workspace for its job logs. The identity gets Reader on the example's resource group,
so whoever applies this needs permission to assign roles. It replaces the legacy
`automation_environment` test; the hybrid worker scale set of that test is not part of the
new module.

```bash
cp terraform.tfvars.example terraform.tfvars
```

```bash
terraform init
```

```bash
terraform apply
```

Runs offline too: `terraform test` plans it against a mocked provider.

This creates billable resources. Run `terraform destroy` when finished.
