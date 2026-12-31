variable "app_name" {
  description = "RFC 1123 lowercase application name."
  type        = string
}

variable "namespace" {
  description = "Target Kubernetes namespace."
  type        = string
}

variable "labels" {
  description = "Common labels applied to all Kubernetes resources."
  type        = map(string)
}

variable "image" {
  description = "Pinned container image reference."
  type        = string
}

variable "image_pull_policy" {
  description = "Container image pull policy."
  type        = string
}

variable "replicas" {
  description = "Number of Deployment replicas."
  type        = number
}

variable "container_port" {
  description = "Container HTTP port."
  type        = number
}

variable "service_port" {
  description = "Service TCP port."
  type        = number
}

variable "service_type" {
  description = "Local Service type (ClusterIP or NodePort)."
  type        = string
}

variable "health_path" {
  description = "HTTP liveness probe path."
  type        = string
}

variable "ready_path" {
  description = "HTTP readiness probe path."
  type        = string
}

variable "config_data" {
  description = "Non-secret ConfigMap data."
  type        = map(string)
}

variable "secret_data" {
  description = "Sensitive Secret data (placeholder-only in version control)."
  type        = map(string)
  sensitive   = true
}

variable "cpu_request" {
  description = "Container CPU request."
  type        = string
}

variable "memory_request" {
  description = "Container memory request."
  type        = string
}

variable "cpu_limit" {
  description = "Container CPU limit."
  type        = string
}

variable "memory_limit" {
  description = "Container memory limit."
  type        = string
}
