# Traffic to other spokes goes through the hub VM, which does the job an Azure Firewall would do
resource "azurerm_route_table" "this" {
  name                = "rt-${var.name}-lab-ukw"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  route {
    name                   = "to-other-spokes"
    address_prefix         = "10.0.0.0/8"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.nva_private_ip
  }
}

# Associates the above route table to the spokes subnet
resource "azurerm_subnet_route_table_association" "this" {
  subnet_id      = azurerm_subnet.this.id
  route_table_id = azurerm_route_table.this.id
}
