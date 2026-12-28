terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
  backend "azurerm" {
    use_azuread_auth     = true
    storage_account_name = "sttfstatenyxx01"
    container_name       = "tfstate"
    key                  = "hub-spoke.tfstate"
  }
}

provider "azurerm" {
  features {}
  resource_providers_to_register = ["Microsoft.Network", "Microsoft.Compute"]
}
