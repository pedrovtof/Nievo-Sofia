output "namespace_name" {
  description = "Created local Kubernetes namespace name."
  value       = kubernetes_namespace_v1.this.metadata[0].name
}

output "service_account_name" {
  description = "Created local Kubernetes ServiceAccount name."
  value       = kubernetes_service_account_v1.this.metadata[0].name
}

output "deployment_name" {
  description = "Created local Kubernetes Deployment name."
  value       = kubernetes_deployment_v1.this.metadata[0].name
}

output "service_name" {
  description = "Created local Kubernetes Service name."
  value       = kubernetes_service_v1.this.metadata[0].name
}
