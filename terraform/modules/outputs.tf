output "environment" {
  description = "Deployed local environment name."
  value       = var.environment
}

output "namespace_name" {
  description = "Local Kubernetes namespace name."
  value       = module.kubernetes.namespace_name
}

output "service_account_name" {
  description = "Local Kubernetes ServiceAccount name."
  value       = module.kubernetes.service_account_name
}

output "deployment_name" {
  description = "Local Kubernetes Deployment name."
  value       = module.kubernetes.deployment_name
}

output "service_name" {
  description = "Local Kubernetes Service name."
  value       = module.kubernetes.service_name
}

output "local_access_hint" {
  description = "Command to forward traffic to the local Kubernetes Service."
  value       = "kubectl port-forward -n ${module.kubernetes.namespace_name} svc/${module.kubernetes.service_name} ${var.service_port}:${var.service_port}"
}
