# Store ID of hub network so it can be accessed easier
output "hub_network_id" {
  value = azurerm_virtual_network.hub.id
}
