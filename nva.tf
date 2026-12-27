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

resource "azurerm_linux_virtual_machine" "nva" {
  name                  = "vm-nva-lab-ukw"
  resource_group_name   = azurerm_resource_group.project.name
  location              = azurerm_resource_group.project.location
  tags                  = local.tags
  size                  = "Standard_F1als_v7"
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.nva.id]
  disk_controller_type  = "NVMe"
  custom_data           = filebase64("${path.module}/nva-cloud-init.yaml")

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
