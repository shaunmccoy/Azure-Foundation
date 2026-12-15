# Azure Bot with a managed identity

Deploys an Azure Bot registration (free F0 tier) that authenticates with a user-assigned
managed identity, the identity itself, and a Log Analytics workspace for the bot's diagnostics.
It replaces the legacy `web_app_bot` test, which registered the bot with an app registration.

The bot application is not part of the example. Host it anywhere that can carry the identity
in the `bot_identity_id` output, then set `bot_endpoint` to its `/api/messages` URL and add
channels with the `azurerm_bot_channel_*` resources.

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
