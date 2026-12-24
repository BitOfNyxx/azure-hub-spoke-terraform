resource "azurerm_resource_group" "project" {
  name     = "rg-hubspoke-lab-uks"
  location = var.location
  tags     = local.tags
}
