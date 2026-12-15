# Offline tests: no Azure credentials needed. Run with `terraform test`.
# The mocked IDs are known at plan time, so the provider checks that every ID handed from one
# module to the next has the right shape.
mock_provider "azurerm" {
  mock_resource "azurerm_log_analytics_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
    }
  }

  mock_resource "azurerm_virtual_network" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet"
    }
  }

  mock_resource "azurerm_subnet" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/Workload"
    }
  }

  mock_resource "azurerm_network_security_group" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/networkSecurityGroups/EXAMPLE-LAB-WORKLOAD-NSG"
    }
  }

  mock_resource "azurerm_network_interface" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/networkInterfaces/EXAMPLE-LAB-BACKEND-VM-NIC"
    }
  }

  mock_resource "azurerm_linux_virtual_machine" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/EXAMPLE-LAB-BACKEND-VM"
    }
  }

  mock_resource "azurerm_lb" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/EXAMPLE-LAB-LB"
    }
  }

  mock_resource "azurerm_lb_backend_address_pool" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/EXAMPLE-LAB-LB/backendAddressPools/web"
    }
  }

  mock_resource "azurerm_lb_probe" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/EXAMPLE-LAB-LB/probes/web"
    }
  }

  mock_resource "azurerm_lb_nat_rule" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/EXAMPLE-LAB-LB/inboundNatRules/backend-vm-ssh"
    }
  }
}

variables {
  subscription_id      = "00000000-0000-0000-0000-000000000000"
  admin_ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDC00XEI5VCmFXFK1sAlwyqplfsAVrVlcTbfKniERa84eNUm1np1Gx0f2fKvnsIxWiATaJXUxZLxLGR9WQseZZXRe6g8c+W3PVKOq6IpFjOgKhNd+XQ6cndRI3xyiB734HTh9zgWn4RKMwL4gDLm1cTFHEZYrWqIf9bV+INnxOzpYX/B5I0awDA2ucmiucmuJpJX9YWIJwKXame0NubamY15+bvCfMY8O+h2VwO0C3kmUKP3WPgKq8Nce5UW9/8rd5dpAFnbbu0KWQt62RW6WyKDK78nwHuoKRt6gXKcqp8Uckw+XU/sanzJJcSNXWbSKjiDvslPKe9hvIi1rfOKfvx test-only" # the throwaway public key from modules/linux_vm/tests
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-LOAD-BALANCER-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = keys(module.load_balancer.backend_address_pool_ids) == ["web"] && keys(module.load_balancer.nat_rule_ids) == ["backend-vm-ssh"]
    error_message = "The load balancer should have the web pool and the SSH NAT rule."
  }

  assert {
    condition     = azurerm_network_interface_backend_address_pool_association.web.ip_configuration_name == "internal"
    error_message = "The VM's IP configuration should join the web pool."
  }
}
