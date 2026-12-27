# Read the spokes map in locals.tf and call the spoke module for each entry
module "spoke" {
  # Location of the module
  source = "./modules/spoke"
  # Loop through each entry in the spokes map in locals.tf
  for_each = local.spokes

  name                = each.key
  address_space       = each.value.address_space
  subnet_prefixes     = each.value.subnet_prefixes
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  tags                = local.tags
  hub_network_name    = azurerm_virtual_network.hub.name
  hub_network_id      = azurerm_virtual_network.hub.id
  allow_rules         = each.value.allow_rules
  ssh_public_key      = var.ssh_public_key
  nva_private_ip      = azurerm_network_interface.nva.private_ip_address
}
