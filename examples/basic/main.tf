module "xss_vuln_scan_lab" {
  source = "../.."

  project_id    = "your-sandbox-gcp-project-id"
  region        = "us-central1"
  zone          = "us-central1-a"
  remediate_xss = false # Flip to true after the initial baseline scan to remediate via VM rehydration
}

output "app_url" {
  value = module.xss_vuln_scan_lab.app_url
}

output "scan_config_id" {
  value = module.xss_vuln_scan_lab.scan_config_id
}
