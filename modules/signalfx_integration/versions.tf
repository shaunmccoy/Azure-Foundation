terraform {
  required_version = ">= 1.14.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.14"
    }
    signalfx = {
      source  = "splunk-terraform/signalfx"
      version = "~> 9.37"
    }
  }
}
