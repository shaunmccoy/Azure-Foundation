# Static site behind an Application Gateway

Deploys a private static website (storage account with a `web` private endpoint) and publishes
it through a WAF-enabled Application Gateway. It replaces three legacy test configs (public IP,
static website, application gateway) that had to be applied in order by hand.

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
