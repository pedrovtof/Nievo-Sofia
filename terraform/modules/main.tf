module "kubernetes" {
  source = "./kubernetes"

  app_name          = var.app_name
  namespace         = var.namespace
  labels            = local.common_labels
  image             = var.image
  image_pull_policy = var.image_pull_policy
  replicas          = var.replicas
  container_port    = var.container_port
  service_port      = var.service_port
  service_type      = var.service_type
  health_path       = var.health_path
  ready_path        = var.ready_path
  config_data       = local.effective_config_data
  secret_data       = local.effective_secret_data
  cpu_request       = var.cpu_request
  memory_request    = var.memory_request
  cpu_limit         = var.cpu_limit
  memory_limit      = var.memory_limit
}
