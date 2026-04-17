provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}

provider "azuredevops" {
  org_service_url = "https://dev.azure.com/leiferiksenau"
}