# Hub network, spokes connect to this one via peering
resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub-lab-uks"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  address_space       = ["10.0.0.0/16"]
  tags                = local.tags
}

# Create network virtual appliance subnet for VM that will handle traffic between spokes
resource "azurerm_subnet" "nva" {
  name                 = "snet-nva"
  resource_group_name  = azurerm_resource_group.project.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.1.0/24"]
}
