provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# Required for google_security_scanner_scan_config, which is exposed via the beta provider.
provider "google-beta" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}
