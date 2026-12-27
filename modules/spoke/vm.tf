# Defines NIC for each spoke VM
resource "azurerm_network_interface" "this" {
  name                = "nic-${var.name}-lab-ukw"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.this.id
    private_ip_address_allocation = "Dynamic"
  }
}

# Three VMs have to fit in a 4 vCPU limit, so this needs a 1 vCPU size that's available in UK West
# This size only supports NVMe disk controllers

resource "azurerm_linux_virtual_machine" "this" {
  name                  = "vm-${var.name}-lab-ukw"
  resource_group_name   = var.resource_group_name
  location              = var.location
  tags                  = var.tags
  size                  = "Standard_F1als_v7"
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.this.id]
  disk_controller_type  = "NVMe"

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
