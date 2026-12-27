# There are two resources as a peering only works once both sides exist

# Peering from the spoke (local) to the hub (remote)
resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                      = "peer-${var.name}-to-hub"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.this.name
  remote_virtual_network_id = var.hub_network_id
  # Accept traffic the hub VM passes on from other spokes
  allow_forwarded_traffic = true
}

# Peering from the hub (local) to the spoke (remote)
resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                      = "peer-hub-to-${var.name}"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = var.hub_network_name
  remote_virtual_network_id = azurerm_virtual_network.this.id
}
