# Defines NIC for nva VM
# ip_forwarding_enabled so that traffic can be passed from spoke to spoke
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

# Linux NVA virtual machine
resource "azurerm_linux_virtual_machine" "nva" {
  name                  = "vm-nva-lab-ukw"
  resource_group_name   = azurerm_resource_group.project.name
  location              = azurerm_resource_group.project.location
  tags                  = local.tags
  size                  = "Standard_F1als_v7"
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.nva.id]
  disk_controller_type  = "NVMe"
  # Loads cloud-config file into VM for setup on provisioning
  custom_data = filebase64("${path.module}/nva-cloud-init.yaml")

  admin_ssh_key {
    username   = "azureuser"
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

# Create Network Security Group associated with the hub
resource "azurerm_network_security_group" "nva" {
  name                = "nsg-nva-lab-ukw"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  tags                = local.tags
}

# Associates the NSG to the Subnet
resource "azurerm_subnet_network_security_group_association" "nva" {
  subnet_id                 = azurerm_subnet.nva.id
  network_security_group_id = azurerm_network_security_group.nva.id
}

# Block all inbound traffic from this network and any peered with it, unless a higher priority rule allows it
resource "azurerm_network_security_rule" "deny_vnet_inbound" {
  name                        = "DenyVnetInBound"
  resource_group_name         = azurerm_resource_group.project.name
  priority                    = 4096
  access                      = "Deny"
  direction                   = "Inbound"
  protocol                    = "*"
  source_address_prefix       = "VirtualNetwork"
  source_port_range           = "*"
  destination_port_range      = "*"
  destination_address_prefix  = "*"
  network_security_group_name = azurerm_network_security_group.nva.name
}

# Destination is the spokes, not "*", so spokes can send traffic through the hub VM but can't connect to it
resource "azurerm_network_security_rule" "allow_ping_between_spokes" {
  name                         = "AllowPingBetweenSpokes"
  resource_group_name          = azurerm_resource_group.project.name
  priority                     = 100
  access                       = "Allow"
  direction                    = "Inbound"
  protocol                     = "Icmp"
  source_address_prefixes      = local.spoke_ranges
  source_port_range            = "*"
  destination_address_prefixes = local.spoke_ranges
  destination_port_range       = "*"
  network_security_group_name  = azurerm_network_security_group.nva.name
}

resource "azurerm_network_security_rule" "allow_ssh_between_spokes" {
  name                         = "AllowSSHBetweenSpokes"
  resource_group_name          = azurerm_resource_group.project.name
  priority                     = 110
  access                       = "Allow"
  direction                    = "Inbound"
  protocol                     = "Tcp"
  source_address_prefixes      = local.spoke_ranges
  source_port_range            = "*"
  destination_address_prefixes = local.spoke_ranges
  destination_port_range       = "22"
  network_security_group_name  = azurerm_network_security_group.nva.name
}
