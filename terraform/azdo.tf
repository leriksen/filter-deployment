resource "azuredevops_project" "azdo-installer" {
  name               = "azdo-installer${var.index}"
  visibility         = "private"
  version_control    = "Git"
  work_item_template = "Basic"
  description        = "Managed by Terraform"
  features = {
    boards       = "disabled"
    repositories = "enabled"
    testplans    = "disabled"
    artifacts    = "disabled"
    pipelines    = "enabled"
  }
}

resource "azuredevops_project" "target_project" {
  name               = var.project
  visibility         = "private"
  version_control    = "Git"
  work_item_template = "Basic"
  description        = "Managed by Terraform"
  features = {
    boards       = "disabled"
    repositories = "enabled"
    testplans    = "disabled"
    artifacts    = "disabled"
    pipelines    = "enabled"
  }
}

data "azuredevops_group" "azdo-installer-project_admin" {
  project_id = azuredevops_project.target_project.id
  name       = "Project Administrators"
}

data "azuredevops_group" "project_admin" {
  project_id = azuredevops_project.azdo-installer.id
  name       = "Project Administrators"
}

data "azuredevops_service_principal" "azdo_sc" {
  display_name = "azdo-sc"
}

resource "azuredevops_group_membership" "azdo_sc" {
  group = data.azuredevops_group.project_admin.descriptor
  members = [
    data.azuredevops_service_principal.azdo_sc.id
  ]
}

resource "azuredevops_serviceendpoint_ssh" "sc_ssh" {
  host                  = azurerm_public_ip.agent-pip.ip_address
  project_id            = azuredevops_project.azdo-installer.id
  service_endpoint_name = "ssh"
  username              = azurerm_linux_virtual_machine.azdo-agent.admin_username
  private_key           = file("~/.ssh/id_rsa")
}

resource "azuredevops_pipeline_authorization" "auth_pipelines_sc_ssh" {
  project_id  = azuredevops_project.azdo-installer.id
  resource_id = azuredevops_serviceendpoint_ssh.sc_ssh.id
  type        = "endpoint"
}

resource "azuredevops_environment" "dev" {
  project_id = azuredevops_project.azdo-installer.id
  name       = module.environment.name
}

resource "azuredevops_securityrole_assignment" "sc_admin_environment" {
  scope       = "distributedtask.environmentreferencerole"
  resource_id = format("%s_%s", azuredevops_project.azdo-installer.id, azuredevops_environment.dev.id)
  identity_id = data.azuredevops_group.project_admin.group_id
  role_name   = "Administrator"
}

resource "azuredevops_pipeline_authorization" "auth_pipelines_env_dev" {
  project_id  = azuredevops_project.azdo-installer.id
  resource_id = azuredevops_environment.dev.id
  type        = "environment"
}


resource "azuredevops_git_repository" "base" {
  project_id = azuredevops_project.azdo-installer.id
  name       = "agent_installer"
  initialization {
    init_type = "Clean"
  }
}

resource "azuredevops_git_repository_file" "install_yml" {
  repository_id       = azuredevops_git_repository.base.id
  file                = "agent-install.yml"
  content             = file("../pipelines/azdo_agent/agent-install.yml")
  branch              = azuredevops_git_repository.base.default_branch
  commit_message      = "committed by terraform"
  overwrite_on_create = false
}

resource "azuredevops_git_repository_file" "uninstall_yml" {
  repository_id       = azuredevops_git_repository.base.id
  file                = "agent-uninstall.yml"
  content             = file("../pipelines/azdo_agent/agent-uninstall.yml")
  branch              = azuredevops_git_repository.base.default_branch
  commit_message      = "committed by terraform"
  overwrite_on_create = false
}

resource "azuredevops_git_repository_file" "test_deploy_yml" {
  repository_id       = azuredevops_git_repository.base.id
  file                = "test-deploy.yml"
  content             = file("../pipelines/azdo_agent/test-deploy.yml")
  branch              = azuredevops_git_repository.base.default_branch
  commit_message      = "committed by terraform"
  overwrite_on_create = false
}

resource "azuredevops_git_repository_file" "install_sh" {
  repository_id       = azuredevops_git_repository.base.id
  file                = "agent-install.sh"
  content             = file("../scripts/agent-install.sh")
  branch              = azuredevops_git_repository.base.default_branch
  commit_message      = "committed by terraform"
  overwrite_on_create = false
}

resource "azuredevops_git_repository_file" "uninstall_sh" {
  repository_id       = azuredevops_git_repository.base.id
  file                = "agent-uninstall.sh"
  content             = file("../scripts/agent-uninstall.sh")
  branch              = azuredevops_git_repository.base.default_branch
  commit_message      = "committed by terraform"
  overwrite_on_create = false
}

resource "azuredevops_build_definition" "install_agent" {
  name       = "Install Agent"
  project_id = azuredevops_project.azdo-installer.id
  repository {
    repo_id   = azuredevops_git_repository.base.id
    repo_type = "TfsGit"
    branch_name = azuredevops_git_repository.base.default_branch
    yml_path = azuredevops_git_repository_file.install_yml.file
  }
}

resource "azuredevops_build_definition" "uninstall_agent" {
  name       = "Uninstall Agent"
  project_id = azuredevops_project.azdo-installer.id
  repository {
    repo_id   = azuredevops_git_repository.base.id
    repo_type = "TfsGit"
    branch_name = azuredevops_git_repository.base.default_branch
    yml_path = azuredevops_git_repository_file.uninstall_yml.file
  }
}

resource "azuredevops_variable_group" "devops_base" {
  name       = "devops-base"
  project_id = azuredevops_project.azdo-installer.id
  description = "Managed By Terraform"
  allow_access = true

  variable {
    name         = "client_id"
    is_secret    = true
    secret_value = file("./.client_id_dev")
  }

  variable {
    name         = "client_secret"
    is_secret    = true
    secret_value = file("./.key_dev")
  }

  variable {
    name         = "tenant_id"
    is_secret    = true
    secret_value = file("./.tenant_id")
  }
}

resource "azuredevops_pipeline_authorization" "auth_pipelines_vg_devops_base" {
  project_id  = azuredevops_project.azdo-installer.id
  resource_id = azuredevops_variable_group.devops_base.id
  type        = "variablegroup"
}
