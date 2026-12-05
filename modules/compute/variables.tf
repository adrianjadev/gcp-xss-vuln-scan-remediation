variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "zone" {
  description = "GCP zone for the VM."
  type        = string
}

variable "vm_name" {
  description = "Compute Engine VM instance name."
  type        = string
}

variable "machine_type" {
  description = "Compute Engine machine type."
  type        = string
}

variable "boot_disk_image" {
  description = "OS image for the VM boot disk."
  type        = string
}

variable "network" {
  description = "VPC network name or self_link."
  type        = string
}

variable "subnetwork" {
  description = "Optional subnetwork name or self_link."
  type        = string
  default     = null
}

variable "external_ip" {
  description = "Pre-allocated static external IPv4 address."
  type        = string
}

variable "network_tags" {
  description = "Network tags attached to the VM."
  type        = list(string)
}

variable "app_port" {
  description = "TCP port the Flask application serves on."
  type        = number
}

variable "app_archive_url" {
  description = "URL of the Flask application tarball."
  type        = string
}

variable "remediate_xss" {
  description = "When true, enables HTML escaping in app.py during VM bootstrap."
  type        = bool
}

variable "labels" {
  description = "Resource labels applied to the VM."
  type        = map(string)
}
