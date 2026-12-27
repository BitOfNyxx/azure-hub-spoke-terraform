resource "azurerm_network_interface" "nva-nic" {
  name                  = "nic-nva-lab-uks"
  location              = azurerm_resource_group.project.location
  resource_group_name   = azurerm_resource_group.project.name
  tags                  = local.tags
  ip_forwarding_enabled = true

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.nva.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.0.0.1"
  }
}
