locals {
  required_apis = toset([
    "compute.googleapis.com",
    "websecurityscanner.googleapis.com",
  ])
}

resource "google_project_service" "required_apis" {
  for_each = local.required_apis

  project                    = var.project_id
  service                    = each.value
  disable_dependent_services = false
  disable_on_destroy         = false
}

module "network" {
  source = "./modules/network"

  project_id            = var.project_id
  region                = var.region
  network               = var.network
  static_ip_name        = var.static_ip_name
  firewall_rule_name    = var.firewall_rule_name
  app_port              = var.app_port
  allowed_source_ranges = var.allowed_source_ranges
  target_tags           = var.network_tags
  enable_iap_ssh        = var.enable_iap_ssh

  depends_on = [google_project_service.required_apis]
}

module "compute" {
  source = "./modules/compute"

  project_id      = var.project_id
  zone            = var.zone
  vm_name         = var.vm_name
  machine_type    = var.machine_type
  boot_disk_image = var.boot_disk_image
  network         = var.network
  subnetwork      = var.subnetwork
  external_ip     = module.network.static_ip_address
  network_tags    = var.network_tags
  app_port        = var.app_port
  app_archive_url = var.app_archive_url
  remediate_xss   = var.remediate_xss
  labels          = var.labels

  depends_on = [google_project_service.required_apis]
}

module "security_scanner" {
  source = "./modules/security_scanner"

  providers = {
    google-beta = google-beta
  }

  project_id             = var.project_id
  display_name           = var.scan_display_name
  starting_urls          = ["http://${module.network.static_ip_address}:${var.app_port}"]
  max_qps                = var.scan_max_qps
  user_agent             = var.scan_user_agent
  export_to_scc          = var.export_to_scc
  schedule_interval_days = var.scan_schedule_interval_days

  depends_on = [
    google_project_service.required_apis,
    module.compute,
    module.network,
  ]
}
