resource "azurerm_resource_group" "rg" {
  location = module.global.location
  name     = "azdo-deploy-agent"
}