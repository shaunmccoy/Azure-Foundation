# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}

variables {
  name                           = "PRIVATELINK-BLOB-EXAMPLE"
  resource_group_name            = "rg"
  location                       = "centralus"
  subnet_id                      = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
  private_connection_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplestorage"
  subresource_names              = ["blob"]
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_private_endpoint.this.private_service_connection[0].is_manual_connection == false
    error_message = "The connection should be auto-approved by default."
  }

  assert {
    condition     = azurerm_private_endpoint.this.private_service_connection[0].subresource_names == tolist(["blob"])
    error_message = "The sub-resource should be passed through."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this.private_dns_zone_group) == 0 && length(azurerm_private_endpoint.this.ip_configuration) == 0
    error_message = "No DNS zone group and no static IP unless asked for."
  }
}

run "dns_zone_group_and_static_ip" {
  command = plan

  variables {
    private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"]
    static_ip_addresses = {
      primary = {
        private_ip_address = "10.0.1.10"
      }
    }
  }

  assert {
    condition     = length(azurerm_private_endpoint.this.private_dns_zone_group[0].private_dns_zone_ids) == 1
    error_message = "The endpoint should register in the zone passed in."
  }

  assert {
    condition     = azurerm_private_endpoint.this.ip_configuration[0].private_ip_address == "10.0.1.10" && azurerm_private_endpoint.this.ip_configuration[0].member_name == "blob"
    error_message = "The static IP should be bound to the sub-resource, with member_name defaulting to it."
  }
}

run "manual_approval" {
  command = plan

  variables {
    is_manual_connection = true
    request_message      = "Access for the example application"
  }

  assert {
    condition     = azurerm_private_endpoint.this.private_service_connection[0].request_message == "Access for the example application"
    error_message = "Manual connections should carry the request message."
  }
}

run "rejects_manual_connection_without_message" {
  command = plan

  variables {
    is_manual_connection = true
  }

  expect_failures = [var.request_message]
}

run "rejects_more_than_one_subresource" {
  command = plan

  variables {
    subresource_names = ["blob", "file"]
  }

  expect_failures = [var.subresource_names]
}
