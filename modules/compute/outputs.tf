output "instance_name" {
  description = "Name of the Compute Engine VM."
  value       = google_compute_instance.xss_demo_vm.name
}

output "instance_self_link" {
  description = "Self link of the Compute Engine VM."
  value       = google_compute_instance.xss_demo_vm.self_link
}

output "instance_id" {
  description = "Unique numeric instance ID of the VM."
  value       = google_compute_instance.xss_demo_vm.instance_id
}
