# Data Lake Storage Gen2

Deploys a Data Lake Storage Gen2 account (`modules/storage_account` with
`hierarchical_namespace_enabled = true`) with one file system, `dfs` and `blob` private
endpoints in a new virtual network, the two private DNS zones, and a Log Analytics workspace
for diagnostics. It replaces the legacy `data_lake` test.

The account has no public endpoint and no shared keys: read and write it with an Entra ID
data role from the virtual network or a network peered with it.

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
