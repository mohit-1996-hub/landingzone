resource "azurerm_resource_group" "landing_rg" {
  for_each = var.landingzone
  name     = each.value.rg_name
  location = each.value.location

}
resource "azurerm_virtual_network" "rg_vnet" {
  depends_on          = [azurerm_resource_group.landing_rg]
  for_each            = var.landingzone
  name                = each.value.vnet_name
  resource_group_name = each.value.rg_name
  location            = each.value.location
  address_space       = each.value.address_space

}
resource "azurerm_subnet" "rg_subnet" {
  depends_on           = [azurerm_virtual_network.rg_vnet]
  for_each             = var.landingzone
  name                 = each.value.subnet_name
  resource_group_name  = each.value.rg_name
  virtual_network_name = each.value.vnet_name
  address_prefixes     = each.value.address_prefixes
}
resource "azurerm_subnet" "bastion_subnet" {
  depends_on = [ azurerm_resource_group.landing_rg,azurerm_virtual_network.rg_vnet ]
  for_each = var.landingzone
  name                 = each.value.subnet_bastion
  resource_group_name  = each.value.rg_name
  virtual_network_name = each.value.vnet_name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "pip" {
  depends_on = [ azurerm_resource_group.landing_rg ]
  for_each            = var.landingzone
  name                = each.value.public_ip
  resource_group_name = each.value.rg_name
  location            = each.value.location
  allocation_method   = each.value.allocation_method

}

resource "azurerm_network_interface" "NIC" {
  depends_on          = [azurerm_subnet.rg_subnet]
  for_each            = var.landingzone
  name                = each.value.net_inter
  resource_group_name = each.value.rg_name
  location            = each.value.location
  ip_configuration {
    name                          = each.value.ip_config_name
    subnet_id                     = data.azurerm_subnet.subnet_data[each.key].id
    private_ip_address_allocation = each.value.private_ip
    
    
  }

}

resource "azurerm_storage_account" "account_name" {
  depends_on = [ azurerm_resource_group.landing_rg ]
  for_each                 = var.landingzone
  name                     = each.value.storage_account_name1
  resource_group_name      = each.value.rg_name
  location                 = each.value.location
  account_tier             = each.value.account_tier
  account_replication_type = each.value.account_replication_type
}
resource "azurerm_bastion_host" "host_name" {
  depends_on          = [azurerm_subnet.rg_subnet]
  for_each            = var.landingzone
  name                = each.value.subnet_bastion
  location            = each.value.location
  resource_group_name = each.value.rg_name

  ip_configuration {
    name                 = each.value.ip_config_name_1
    subnet_id            = azurerm_subnet.bastion_subnet[each.key].id
    public_ip_address_id = azurerm_public_ip.pip[each.key].id
    
   
  }
}

resource "azurerm_linux_virtual_machine" "rg_vm" {
  depends_on                      = [azurerm_network_interface.NIC]
  for_each                        = var.landingzone
  name                            = each.value.vm_name
  resource_group_name             = each.value.rg_name
  location                        = each.value.location
  size                            = each.value.vm_size
  admin_username                  = each.value.admin_username
  admin_password                  = each.value.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.NIC[each.key].id, ]
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
  source_image_reference {
    publisher = "canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}