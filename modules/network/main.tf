resource "google_compute_address" "static_ip" {
  project      = var.project_id
  name         = var.static_ip_name
  region       = var.region
  address_type = "EXTERNAL"
  network_tier = "PREMIUM"
}

# Scoped to target_tags rather than the entire VPC to enforce least-privilege network exposure.
resource "google_compute_firewall" "enable_wss_scan" {
  project     = var.project_id
  name        = var.firewall_rule_name
  network     = var.network
  direction   = "INGRESS"
  priority    = 1000
  description = "Allow Cloud Web Security Scanner and browser verification access to the Flask demo port."

  allow {
    protocol = "tcp"
    ports    = [tostring(var.app_port)]
  }

  source_ranges = var.allowed_source_ranges
  target_tags   = var.target_tags
}

resource "google_compute_firewall" "allow_iap_ssh" {
  count = var.enable_iap_ssh ? 1 : 0

  project     = var.project_id
  name        = "${var.firewall_rule_name}-iap-ssh"
  network     = var.network
  direction   = "INGRESS"
  priority    = 1000
  description = "Allow SSH access exclusively via Google Identity-Aware Proxy (IAP)."

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["35.235.240.0/20"]
  target_tags   = var.target_tags
}
