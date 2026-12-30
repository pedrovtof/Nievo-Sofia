# Root Terragrunt configuration for strictly local Kubernetes development.
# Uses a local Terraform state backend stored under gitignored terraform/.state/.
# Ensure *.tfstate, *.tfstate.*, .terraform/, .terragrunt-cache/, terraform/.state/,
# and *.tfvars are excluded in .gitignore before running terragrunt locally.

locals {
  app_name           = "sofia"
  kubeconfig_path    = "~/.kube/config"
  kubeconfig_context = "[[KUBECONFIG_CONTEXT]]"
}

remote_state {
  backend = "local"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    path = "${get_parent_terragrunt_dir()}/.state/${path_relative_to_include()}/terraform.tfstate"
  }
}

inputs = {
  app_name           = local.app_name
  kubeconfig_path    = local.kubeconfig_path
  kubeconfig_context = local.kubeconfig_context
}
