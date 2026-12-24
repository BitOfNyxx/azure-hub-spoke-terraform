resource "azurerm_resource_group" "project" {
  name     = "rg-hubspoke-lab-uks"
  location = "UK South"
  tags = {
    owner = "nyxx",
    region = "UK South"
  }
}
