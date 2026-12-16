hub_subscription_id = "00000000-0000-0000-0000-000000000002"
subscription_id     = "00000000-0000-0000-0000-000000000002"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "PRODDR"
tla                 = "HUB"
business_unit       = "INFR"
cost_center         = "0000"
location            = "eastus2"

agent_devops_url          = "https://dev.azure.com/example-org"
agent_devops_project_name = "example-project"
agent_admin_username      = "azdoagent"

# Static agent VMs. agent_pat_token comes from TF_VAR_agent_pat_token.
number_of_vms       = 2
agent_pool_name     = "PRODDR-HUB-DEVOPS-AGENT-POOL"
agent_linux_dialect = "debian"
agent_linux_image = {
  publisher = "Canonical"
  offer     = "ubuntu-24_04-lts"
  sku       = "server"
}

# RHEL alternative:
# agent_linux_dialect = "rhel"
# agent_linux_image = {
#   publisher = "RedHat"
#   offer     = "RHEL"
#   sku       = "9-lvm-gen2"
# }

# Scale-set agents. scaleset_pat_token comes from TF_VAR_scaleset_pat_token.
scaleset_enabled      = false
agent_scale_pool_name = "PRODDR-HUB-SCALESET-POOL"

# Set when the agent image was built from a marketplace offer (e.g. a CIS hardened image):
# plan = {
#   name      = "<plan>"
#   product   = "<offer>"
#   publisher = "<publisher>"
# }

# Compute gallery created by hub-base in the LAB hub.
img_subscription_id     = "00000000-0000-0000-0000-000000000005"
img_resource_group_name = "CUS-HUB-X-IMAGEGALLERY-RG"
img_gallery_name        = "CUSHUBXIMAGEGALLERY"
img_name                = "DevOps-Agent-Ubuntu"
