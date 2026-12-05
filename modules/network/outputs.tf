output "static_ip_address" {
  description = "Allocated external IPv4 address."
  value       = google_compute_address.static_ip.address
}

output "static_ip_self_link" {
  description = "Self link of the static IP resource."
  value       = google_compute_address.static_ip.self_link
}

output "firewall_rule_self_link" {
  description = "Self link of the Web Security Scanner ingress firewall rule."
  value       = google_compute_firewall.enable_wss_scan.self_link
}
