# Sensitive placeholder-only variables for local Kubernetes Secrets.
# Override via TF_VAR_* environment variables or gitignored *.tfvars files;
# never commit real credentials or *.tfvars to version control.

variable "app_secret_placeholder" {
  description = "Placeholder application secret key value (override locally via TF_VAR_app_secret_placeholder)."
  type        = string
  sensitive   = true
  default     = "[[REPLACE_WITH_LOCAL_SECRET]]"
}

variable "extra_secret_data" {
  description = "Optional extra sensitive key/value pairs merged into the local Kubernetes Secret."
  type        = map(string)
  sensitive   = true
  default     = {}
}
