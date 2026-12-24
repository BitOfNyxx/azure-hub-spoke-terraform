# Spoke network, uses values passed in by the root module to create virtual network
resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.name}-lab-uks"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.address_space
  tags                = var.tags
}

# Create subnet called snet-workload where VMs will live
resource "azurerm_subnet" "this" {
  name                 = "snet-workload"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = var.subnet_prefixes
}
