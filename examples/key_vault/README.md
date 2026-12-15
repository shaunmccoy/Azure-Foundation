# Private Key Vault

Deploys a Key Vault with Azure RBAC, purge protection and no public endpoint, its private
endpoint in a new virtual network, the `privatelink.vaultcore.azure.net` zone, and a Log
Analytics workspace for its audit logs. One principal is granted *Key Vault Secrets User*, so
whoever applies this needs permission to assign roles. It replaces the legacy `key_vault` test.

Purge protection is always on: after `terraform destroy` the vault name stays reserved for the
soft-delete retention period, which the example sets to the 7-day minimum.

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
