# Internal load balancer with a backend VM

Deploys an internal Standard load balancer with two private frontends, a health-probed
load-balancing rule (port 80 to a small web page on the VM) and an inbound NAT rule (port 2222
to SSH on the VM), one Ubuntu VM built with `modules/linux_vm`, the virtual network, a network
security group and a Log Analytics workspace. It replaces the legacy `load_balancer` test.

The VM accepts only the SSH key in `admin_ssh_public_key`; there is no password. Both frontends
are private, so test from the virtual network or a network peered with it.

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
