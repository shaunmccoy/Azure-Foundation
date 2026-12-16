# Private Databricks workspace

Deploys a premium, VNet-injected Azure Databricks workspace with no public endpoint, its
`databricks_ui_api` and `browser_authentication` private endpoints, a virtual network with
the two delegated cluster subnets and their security group, a private DNS zone and a Log
Analytics workspace. It replaces the legacy `data_brick_workspace` test.

Open the workspace from the virtual network or a network peered with it. Clusters also need an
egress path (NAT gateway or firewall) on the cluster subnets, which the example leaves out.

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
