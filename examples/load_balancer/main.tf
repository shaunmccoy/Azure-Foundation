# An internal Standard load balancer in front of one Linux VM: a load-balancing rule for a web
# page on one frontend, and an inbound NAT rule for SSH to the VM on a second frontend.
# Self-contained: creates its own resource group, network, security group and workspace.
#
# Both frontends are private. Test from a machine in the virtual network or one peered with it:
#   curl http://10.0.1.4/                  (load-balancing rule)
#   ssh -p 2222 azureadmin@10.0.1.5        (inbound NAT rule)

locals {
  web_port = 8080

  # Python's built-in web server gives the health probe something to hit without the VM
  # needing outbound internet access to install packages.
  cloud_init = <<-EOT
    #cloud-config
    write_files:
      - path: /var/www/index.html
        content: |
          Hello from the load balancer example.
      - path: /etc/systemd/system/example-web.service
        content: |
          [Unit]
          Description=Example web page
          After=network-online.target

          [Service]
          DynamicUser=yes
          ExecStart=/usr/bin/python3 -m http.server ${local.web_port} --directory /var/www
          Restart=always

          [Install]
          WantedBy=multi-user.target
    runcmd:
      - systemctl daemon-reload
      - systemctl enable --now example-web.service
  EOT
}

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-LOAD-BALANCER-RG"
  location = var.location
  tags     = var.tags
}

module "log_analytics" {
  source = "../../modules/log_analytics"

  name                = "${var.name_prefix}-LOGS"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  retention_in_days   = 30
  sentinel_enabled    = false
  tags                = var.tags
}

module "vnet" {
  source = "../../modules/vnet"

  name                       = "${var.name_prefix}-VNET"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  address_space              = ["10.0.0.0/22"]
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  subnets = {
    Workload = { address_prefixes = ["10.0.1.0/24"] }
  }
}

# A Standard load balancer delivers nothing to a machine unless a security group allows it.
# The module's baseline already allows SSH from the virtual network and denies the rest.
module "network_security_group" {
  source = "../../modules/network_security_group"

  name                       = "${var.name_prefix}-WORKLOAD-NSG"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  rules = {
    Allow-Web-From-VNet = {
      priority                = 200
      direction               = "Inbound"
      access                  = "Allow"
      protocol                = "Tcp"
      destination_port_ranges = [tostring(local.web_port)]
      source_address_prefixes = ["VirtualNetwork"]
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "workload" {
  subnet_id                 = module.vnet.subnet_ids["Workload"]
  network_security_group_id = module.network_security_group.id
}

module "backend_vm" {
  source = "../../modules/linux_vm"

  name                       = "${var.name_prefix}-BACKEND-VM"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  subnet_id                  = module.vnet.subnet_ids["Workload"]
  private_ip_address         = "10.0.1.10" # static, so it can never take a frontend address
  size                       = "Standard_B2s"
  admin_ssh_public_key       = var.admin_ssh_public_key
  custom_data                = base64encode(local.cloud_init)
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  source_image_reference = {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
  }
}

module "load_balancer" {
  source = "../../modules/load_balancer"

  name                       = "${var.name_prefix}-LB"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  frontend_ip_configurations = {
    web   = { subnet_id = module.vnet.subnet_ids["Workload"], private_ip_address = "10.0.1.4" }
    admin = { subnet_id = module.vnet.subnet_ids["Workload"], private_ip_address = "10.0.1.5" }
  }

  backend_address_pools = ["web"]

  probes = {
    web = { port = local.web_port, protocol = "Http", request_path = "/" }
  }

  rules = {
    web = {
      frontend_ip_configuration_name = "web"
      backend_address_pool_name      = "web"
      probe_name                     = "web"
      frontend_port                  = 80
      backend_port                   = local.web_port
    }
  }

  nat_rules = {
    backend-vm-ssh = {
      frontend_ip_configuration_name = "admin"
      frontend_port                  = 2222
      backend_port                   = 22
    }
  }
}

# The module creates pools and NAT rules; membership is the caller's to declare.
resource "azurerm_network_interface_backend_address_pool_association" "web" {
  network_interface_id    = module.backend_vm.network_interface_id
  ip_configuration_name   = module.backend_vm.ip_configuration_name
  backend_address_pool_id = module.load_balancer.backend_address_pool_ids["web"]
}

resource "azurerm_network_interface_nat_rule_association" "ssh" {
  network_interface_id  = module.backend_vm.network_interface_id
  ip_configuration_name = module.backend_vm.ip_configuration_name
  nat_rule_id           = module.load_balancer.nat_rule_ids["backend-vm-ssh"]
}
