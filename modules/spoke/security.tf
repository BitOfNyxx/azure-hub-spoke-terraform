# Create Network Security Group with spokes name
resource "azurerm_network_security_group" "this" {
  name                = "nsg-${var.name}-lab-uks"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# Associates the NSG to the Subnet
resource "azurerm_subnet_network_security_group_association" "this" {
  subnet_id                 = azurerm_subnet.this.id
  network_security_group_id = azurerm_network_security_group.this.id
}

# Block all inbound traffic from this network and any peered with it, unless a higher priority rule allows it
resource "azurerm_network_security_rule" "deny_vnet_inbound" {
  name                        = "DenyVnetInBound"
  resource_group_name         = var.resource_group_name
  priority                    = 4096
  access                      = "Deny"
  direction                   = "Inbound"
  protocol                    = "*"
  source_address_prefix       = "VirtualNetwork"
  source_port_range           = "*"
  destination_port_range      = "*"
  destination_address_prefix  = "*"
  network_security_group_name = azurerm_network_security_group.this.name
}
