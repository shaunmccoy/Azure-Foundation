# Private Machine Learning workspace

Deploys an Azure Machine Learning workspace with no public endpoint and a managed network
for compute, plus what it depends on: a storage account, a Key Vault, a virtual network with
private endpoints for all three, five private DNS zones and a Log Analytics workspace. It
replaces the legacy `machine_learning_workspace` test.

Apply it as Owner or User Access Administrator: Azure grants the workspace identity its roles.
Studio users connect from the virtual network and need Storage Blob Data roles of their own.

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
