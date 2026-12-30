resource "kubernetes_service_v1" "this" {
  metadata {
    name      = "${var.app_name}-svc"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
    labels    = var.labels
  }

  spec {
    type = var.service_type

    selector = {
      "app.kubernetes.io/name" = var.app_name
    }

    port {
      name        = "http"
      protocol    = "TCP"
      port        = var.service_port
      target_port = "http"
    }
  }
}
