hub_subscription_id = "00000000-0000-0000-0000-000000000005"
subscription_id     = "00000000-0000-0000-0000-000000000005"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "LAB"
tla                 = "wdc"
business_unit       = "INFR"
cost_center         = "0000"
location            = "centralus"

admin_username = "azadmin"
vm_size        = "Standard_D2s_v5"

# Names are generated: <region><tla><env>001, 002, ...
adds_vms = [
  { ip_address = "10.102.128.4", zone = "1" },
  { ip_address = "10.102.128.5", zone = "2" },
]
