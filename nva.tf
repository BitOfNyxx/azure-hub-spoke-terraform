resource "azurerm_network_interface" "nva" {
  name                  = "nic-nva-lab-ukw"
  location              = azurerm_resource_group.project.location
  resource_group_name   = azurerm_resource_group.project.name
  tags                  = local.tags
  ip_forwarding_enabled = true

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.nva.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.0.1.4"
  }
}
