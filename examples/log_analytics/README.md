# Log Analytics workspace with solutions

Deploys a Log Analytics workspace (30-day retention, Sentinel off) with the
`SQLAdvancedThreatProtection` and `SQLVulnerabilityAssessment` gallery solutions. It replaces
the legacy `solution` test.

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
