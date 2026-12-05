terraform {
  required_providers {
    google-beta = {
      source = "hashicorp/google-beta"
    }
  }
}

resource "google_security_scanner_scan_config" "this" {
  provider = google-beta

  project                           = var.project_id
  display_name                      = var.display_name
  starting_urls                     = var.starting_urls
  target_platforms                  = ["COMPUTE"]
  max_qps                           = var.max_qps
  user_agent                        = var.user_agent
  export_to_security_command_center = var.export_to_scc
  blacklist_patterns                = length(var.blacklist_patterns) > 0 ? var.blacklist_patterns : null

  # Authentication block omitted -> matches lab setting "Authentication: None".
  # Schedule block omitted when schedule_interval_days is null -> matches "Schedule: Never".
  dynamic "schedule" {
    for_each = var.schedule_interval_days != null ? [var.schedule_interval_days] : []
    content {
      interval_duration_days = schedule.value
    }
  }
}
