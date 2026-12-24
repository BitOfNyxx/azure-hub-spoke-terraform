module "spoke" {
  source   = "./modules/spoke"
  for_each = local.spokes

  name                = each.key
  address_space       = each.value.address_space
  subnet_prefixes     = each.value.subnet_prefixes
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  tags                = local.tags
}
