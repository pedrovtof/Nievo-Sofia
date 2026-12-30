resource "kubernetes_service_account_v1" "this" {
  metadata {
    name      = "${var.app_name}-sa"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
    labels    = var.labels
  }

  automount_service_account_token = false
}
