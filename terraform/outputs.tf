output "client_config" {
  value = data.azurerm_client_config.current
}

output "pip" {
  value = azurerm_public_ip.agent-pip.ip_address
}