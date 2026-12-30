variable "environment" {
  description = "Target local environment name (e.g., dev, stg, prd)."
  type        = string

  validation {
    condition     = contains(["dev", "stg", "prd"], var.environment) || can(regex("^[a-z0-9-]+$", var.environment))
    error_message = "The environment variable must be dev, stg, prd, or a lowercase RFC 1123 slug."
  }
}

variable "app_name" {
  description = "RFC 1123 lowercase application name."
  type        = string
}

variable "namespace" {
  description = "Target Kubernetes namespace in the local cluster."
  type        = string
}

variable "kubeconfig_path" {
  description = "Local kubeconfig file path."
  type        = string
  default     = "~/.kube/config"
}

variable "kubeconfig_context" {
  description = "Local Kubernetes context name (kind, minikube, k3d, docker-desktop, rancher-desktop, or microk8s)."
  type        = string
  default     = ""
}

variable "image" {
  description = "Pinned container image reference for the application workload."
  type        = string
  default     = "sofia-api:[[IMAGE_TAG]]"
}

variable "image_pull_policy" {
  description = "Container image pull policy for the local cluster (IfNotPresent or Never)."
  type        = string
  default     = "IfNotPresent"

  validation {
    condition     = contains(["IfNotPresent", "Never"], var.image_pull_policy)
    error_message = "image_pull_policy must be IfNotPresent or Never."
  }
}

variable "replicas" {
  description = "Number of Deployment replicas."
  type        = number
  default     = 1
}

variable "container_port" {
  description = "Container HTTP port exposed by the application."
  type        = number
  default     = 8000
}

variable "service_port" {
  description = "Kubernetes Service TCP port."
  type        = number
  default     = 80
}

variable "service_type" {
  description = "Local Kubernetes Service type (ClusterIP or NodePort)."
  type        = string
  default     = "ClusterIP"

  validation {
    condition     = contains(["ClusterIP", "NodePort"], var.service_type)
    error_message = "service_type must be ClusterIP or NodePort for local-only deployments."
  }
}

variable "health_path" {
  description = "HTTP path for the container liveness probe."
  type        = string
  default     = "/api/v1/health"
}

variable "ready_path" {
  description = "HTTP path for the container readiness probe."
  type        = string
  default     = "/api/v1/health"
}

variable "config_data" {
  description = "Non-secret key/value pairs merged into the application ConfigMap."
  type        = map(string)
  default = {
    LOG_LEVEL = "info"
  }
}

variable "cpu_request" {
  description = "Container CPU request."
  type        = string
  default     = "100m"
}

variable "memory_request" {
  description = "Container memory request."
  type        = string
  default     = "128Mi"
}

variable "cpu_limit" {
  description = "Container CPU limit."
  type        = string
  default     = "500m"
}

variable "memory_limit" {
  description = "Container memory limit."
  type        = string
  default     = "512Mi"
}

variable "extra_labels" {
  description = "Optional extra labels merged onto all local Kubernetes resources."
  type        = map(string)
  default     = {}
}
