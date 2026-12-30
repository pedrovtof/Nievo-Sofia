# Read-only local Kubernetes data source examples.
# Uncomment only if you need to look up pre-existing local cluster resources.

# data "kubernetes_namespace_v1" "existing" {
#   metadata {
#     name = var.namespace
#   }
# }

# data "kubernetes_config_map_v1" "existing" {
#   metadata {
#     name      = "${var.app_name}-config"
#     namespace = var.namespace
#   }
# }

# data "kubernetes_secret_v1" "existing" {
#   metadata {
#     name      = "${var.app_name}-secret"
#     namespace = var.namespace
#   }
# }
