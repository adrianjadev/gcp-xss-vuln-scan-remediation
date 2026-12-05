output "scan_config_name" {
  description = "Server-generated resource name (projects/{project}/scanConfigs/{id})."
  value       = google_security_scanner_scan_config.this.name
}

output "scan_config_id" {
  description = "Extracted ScanConfig ID for CLI commands."
  value       = element(split("/", google_security_scanner_scan_config.this.name), length(split("/", google_security_scanner_scan_config.this.name)) - 1)
}
