# Local dev environment Terragrunt configuration (zero cloud dependencies).
# Override app_secret_placeholder locally via TF_VAR_app_secret_placeholder before running.

include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../modules"
}

locals {
  environment = "dev"
}

inputs = {
  environment            = local.environment
  namespace              = "sofia-dev"
  image                  = "sofia-api:[[IMAGE_TAG]]"
  image_pull_policy      = "IfNotPresent"
  replicas               = 1
  container_port         = 8000
  service_port           = 80
  service_type           = "ClusterIP"
  health_path            = "/api/v1/health"
  ready_path             = "/api/v1/health"
  config_data            = { LOG_LEVEL = "debug" }
  app_secret_placeholder = get_env("TF_VAR_app_secret_placeholder", "[[REPLACE_WITH_LOCAL_SECRET]]")
}
