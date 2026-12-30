locals {
  name_prefix = "${var.app_name}-${var.environment}"

  common_labels = merge(
    {
      "app.kubernetes.io/name"       = var.app_name
      "app.kubernetes.io/instance"   = local.name_prefix
      "app.kubernetes.io/managed-by" = "terraform"
      "environment"                  = var.environment
      "deployment.scope"             = "local"
    },
    var.extra_labels,
  )

  effective_config_data = merge(
    {
      APP_NAME = var.app_name
      APP_ENV  = var.environment
    },
    var.config_data,
  )

  effective_secret_data = merge(
    {
      APP_SECRET_KEY = var.app_secret_placeholder
    },
    var.extra_secret_data,
  )
}
