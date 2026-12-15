# A Log Analytics workspace with two gallery solutions, the modern form of the legacy
# "solution" test. Sentinel is left off and retention is the 30-day minimum to keep a lab cheap.

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-LOG-ANALYTICS-RG"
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

  solutions = {
    SQLAdvancedThreatProtection = { product = "OMSGallery/SQLAdvancedThreatProtection" }
    SQLVulnerabilityAssessment  = { product = "OMSGallery/SQLVulnerabilityAssessment" }
  }
}
