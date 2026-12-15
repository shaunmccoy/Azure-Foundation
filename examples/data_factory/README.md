# Private Data Factory

Deploys a Data Factory with a managed virtual network and its AutoResolve integration runtime,
no public endpoint, private endpoints for the service and for Data Factory Studio in a new
virtual network, the two private DNS zones, and a Log Analytics workspace for diagnostics.
It replaces the legacy `data_factory` test.

Studio and the factory APIs are reachable only from the virtual network or a network peered
with it.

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
