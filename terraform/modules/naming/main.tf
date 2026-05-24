locals {
  workload_prefix   = replace(lower(coalesce(var.prefix_override, var.workload_name)), "/[^a-z0-9]/", "")
  environment_token = replace(lower(var.environment), "/[^a-z0-9]/", "")
  location_token    = replace(lower(var.location), "/[^a-z0-9]/", "")
  instance_token    = replace(lower(var.instance), "/[^a-z0-9]/", "")

  resource_group_name = substr(join("-", compact(["rg", local.workload_prefix, local.environment_token, local.location_token, local.instance_token])), 0, 90)
  managed_identity    = substr(join("-", compact(["id", local.workload_prefix, local.environment_token, local.location_token, local.instance_token])), 0, 128)
  key_vault_name      = substr(join("", compact(["kv", local.workload_prefix, local.environment_token, local.location_token, local.instance_token])), 0, 24)
  storage_account     = substr(join("", compact(["st", local.workload_prefix, local.environment_token, local.location_token, local.instance_token])), 0, 24)
  acr_name            = substr(join("", compact(["cr", local.workload_prefix, local.environment_token, local.location_token, local.instance_token])), 0, 50)
  container_group     = substr(join("-", compact(["cg", local.workload_prefix, local.environment_token, local.location_token, local.instance_token])), 0, 63)
  results_container   = substr(join("-", compact([local.workload_prefix, "results"])), 0, 63)
  certificate_name    = substr(join("-", compact([local.workload_prefix, "assessment", "cert"])), 0, 127)
  app_display_name    = "ZeroTrustAssessment ${upper(var.environment)} ${var.instance}"
}
