# Private Synapse workspace

Deploys a Synapse workspace (Entra ID-only, managed virtual network, no public endpoint, no
dedicated SQL pool), its Data Lake Gen2 account, three private endpoints with their DNS zones
and a Log Analytics workspace. Replaces the legacy `sql_synapse` test and its SQL password.

Terraform creates the file system through the storage data plane: run it from a machine in
`terraform_runner_subnet_id`, as an identity that may assign roles. Spark pools and pipelines
need a managed private endpoint to the lake as well, created and approved in Synapse Studio.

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
