# Create azure resource group using defined location and tags. Name stays hardcoded
resource "azurerm_resource_group" "project" {
  name     = "rg-hubspoke-lab-ukw"
  location        = var.location
  tags     = local.tags
}
