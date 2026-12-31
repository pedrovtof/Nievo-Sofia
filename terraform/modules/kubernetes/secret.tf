resource "kubernetes_secret_v1" "this" {
  metadata {
    name      = "${var.app_name}-secret"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
    labels    = var.labels
  }

  type = "Opaque"
  data = var.secret_data
}
