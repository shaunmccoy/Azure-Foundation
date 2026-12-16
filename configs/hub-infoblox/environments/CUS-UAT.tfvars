hub_subscription_id = "00000000-0000-0000-0000-000000000003"
subscription_id     = "00000000-0000-0000-0000-000000000003"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "UAT"
tla                 = "ddi"
business_unit       = "INFR"
cost_center         = "0000"
location            = "centralus"

admin_username = "azadmin"
vm_size        = "Standard_D8s_v5"

# Carried over from the original build and long superseded. Replace with a currently
# published NIOS offer: az vm image list --publisher infoblox --all -o table
infoblox_image = {
  offer = "infoblox-cp-v1405"
  sku   = "cp-v1405"
}

# Names are generated: <prefix>INFOBLOX01, 02, ...
infoblox_vms = [
  { ip_address = "10.102.64.36", zone = "1" },
  { ip_address = "10.102.64.37", zone = "2" },
]

# On-premises grid master and members (placeholders).
grid_member_addresses = ["192.168.10.1", "192.168.10.220", "192.168.20.220"]
