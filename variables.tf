variable "project_id" {
  description = "Google Cloud project ID where resources will be provisioned."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a valid GCP project ID (6-30 lowercase letters, digits, or hyphens)."
  }
}

variable "region" {
  description = "GCP region for the static external IP address."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone for the Compute Engine VM instance (must belong to var.region)."
  type        = string
  default     = "us-central1-a"

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]-[a-z]$", var.zone))
    error_message = "zone must be a valid GCP zone name (e.g., us-central1-a)."
  }
}

variable "network" {
  description = "VPC network name or self_link to attach the VM and firewall rule to."
  type        = string
  default     = "default"
}

variable "subnetwork" {
  description = "Optional subnetwork name or self_link. Leave null when using auto-mode/default VPC."
  type        = string
  default     = null
}

variable "static_ip_name" {
  description = "Name of the regional static external IP address."
  type        = string
  default     = "xss-test-ip-address"
}

variable "firewall_rule_name" {
  description = "Name of the ingress firewall rule permitting Web Security Scanner access."
  type        = string
  default     = "enable-wss-scan"
}

variable "allowed_source_ranges" {
  description = "CIDR blocks allowed to reach the Flask application port. Defaults to 0.0.0.0/0 as required for public Web Security Scanner crawling."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_iap_ssh" {
  description = "Whether to create an ingress firewall rule allowing SSH via Identity-Aware Proxy (35.235.240.0/20). Useful when deploying into a custom VPC without default-allow-ssh."
  type        = bool
  default     = false
}

variable "vm_name" {
  description = "Name of the Compute Engine VM hosting the Flask demo application."
  type        = string
  default     = "xss-test-vm-instance"
}

variable "machine_type" {
  description = "Compute Engine machine type."
  type        = string
  default     = "e2-micro"
}

variable "boot_disk_image" {
  description = "OS image family or self_link for the VM boot disk."
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "app_port" {
  description = "TCP port on which the Flask web application listens."
  type        = number
  default     = 8080

  validation {
    condition     = var.app_port >= 1 && var.app_port <= 65535
    error_message = "app_port must be a valid TCP port between 1 and 65535."
  }
}

variable "app_archive_url" {
  description = "HTTPS URL of the Flask demo application tarball."
  type        = string
  default     = "https://storage.googleapis.com/cloud-training/GCPSEC-ScannerAppEngine/flask_code.tar"
}

variable "remediate_xss" {
  description = "Toggle XSS remediation in app.py. Set to false for the initial vulnerable scan, then true to rehydrate the VM with HTML output escaping enabled."
  type        = bool
  default     = false
}

variable "network_tags" {
  description = "Network tags applied to the VM and targeted by the ingress firewall rule."
  type        = list(string)
  default     = ["xss-scanner-target"]
}

variable "scan_display_name" {
  description = "Display name for the Cloud Web Security Scanner scan configuration."
  type        = string
  default     = "Cross-Site Scripting scan"
}

variable "scan_max_qps" {
  description = "Maximum queries per second for Web Security Scanner (valid range: 5 to 20)."
  type        = number
  default     = 15

  validation {
    condition     = var.scan_max_qps >= 5 && var.scan_max_qps <= 20
    error_message = "scan_max_qps must be between 5 and 20 inclusively."
  }
}

variable "scan_user_agent" {
  description = "User agent emulated by Web Security Scanner."
  type        = string
  default     = "CHROME_LINUX"

  validation {
    condition     = contains(["USER_AGENT_UNSPECIFIED", "CHROME_LINUX", "CHROME_ANDROID", "SAFARI_IPHONE"], var.scan_user_agent)
    error_message = "scan_user_agent must be one of USER_AGENT_UNSPECIFIED, CHROME_LINUX, CHROME_ANDROID, or SAFARI_IPHONE."
  }
}

variable "export_to_scc" {
  description = "Whether to export Web Security Scanner findings to Security Command Center (ENABLED or DISABLED)."
  type        = string
  default     = "ENABLED"

  validation {
    condition     = contains(["ENABLED", "DISABLED"], var.export_to_scc)
    error_message = "export_to_scc must be ENABLED or DISABLED."
  }
}

variable "scan_schedule_interval_days" {
  description = "Optional recurring scan interval in days. Leave null to match the lab setting (Schedule: Never / manual runs only)."
  type        = number
  default     = null
}

variable "labels" {
  description = "Labels to apply to label-supporting resources."
  type        = map(string)
  default = {
    environment = "sandbox"
    scenario    = "cymbal-bank-xss-demo"
    managed_by  = "terraform"
  }
}
