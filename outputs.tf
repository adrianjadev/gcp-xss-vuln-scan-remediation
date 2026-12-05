output "static_ip_address" {
  description = "Reserved regional static external IP address attached to the VM."
  value       = module.network.static_ip_address
}

output "app_url" {
  description = "Public HTTP URL of the Cymbal Bank Flask demo application."
  value       = "http://${module.network.static_ip_address}:${var.app_port}"
}

output "vm_self_link" {
  description = "Self link of the Compute Engine VM instance."
  value       = module.compute.instance_self_link
}

output "remediation_status" {
  description = "Indicates whether HTML escaping remediation is active on the deployed VM."
  value       = var.remediate_xss ? "REMEDIATED (HTML escaping enabled)" : "VULNERABLE (XSS baseline)"
}

output "scan_config_name" {
  description = "Full resource name of the Web Security Scanner ScanConfig (used with gcloud/API to start scan runs)."
  value       = module.security_scanner.scan_config_name
}

output "scan_config_id" {
  description = "Numeric/server-generated ScanConfig ID extracted from the resource name."
  value       = module.security_scanner.scan_config_id
}
