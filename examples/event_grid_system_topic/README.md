# Event Grid system topic for a storage account

Deploys a storage account, an Event Grid system topic that publishes the account's events,
with a managed identity for delivery, and a Log Analytics workspace for the diagnostics of
both. It replaces the legacy `event_grid_system` test.

The example creates no event subscriptions, and the storage account has no public endpoint
and no private endpoint: add both before expecting events to flow.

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
