# Recovery Services vault

Deploys a Recovery Services vault with locally redundant backup storage and a Log Analytics
workspace that receives its diagnostics. It replaces the legacy `recovery_vault` test. Backup
policies and protected items are added on top with the `azurerm_backup_*` resources.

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
