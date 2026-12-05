variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "GCP region for the static external IP."
  type        = string
}

variable "network" {
  description = "VPC network name or self_link."
  type        = string
}

variable "static_ip_name" {
  description = "Name of the static external IP address."
  type        = string
}

variable "firewall_rule_name" {
  description = "Name of the ingress firewall rule allowing HTTP app traffic."
  type        = string
}

variable "app_port" {
  description = "Application TCP port to expose."
  type        = number
}

variable "allowed_source_ranges" {
  description = "Source CIDR ranges permitted to reach var.app_port."
  type        = list(string)
}

variable "target_tags" {
  description = "Network tags restricting which VMs receive the ingress rule."
  type        = list(string)
}

variable "enable_iap_ssh" {
  description = "Create an optional firewall rule allowing SSH exclusively from Google IAP range (35.235.240.0/20)."
  type        = bool
  default     = false
}
