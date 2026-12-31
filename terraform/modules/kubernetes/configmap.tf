resource "kubernetes_config_map_v1" "this" {
  metadata {
    name      = "${var.app_name}-config"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
    labels    = var.labels
  }

  data = var.config_data
}
