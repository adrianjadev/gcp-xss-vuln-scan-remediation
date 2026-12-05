variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "display_name" {
  description = "Human-readable name for the Web Security Scanner ScanConfig."
  type        = string
}

variable "starting_urls" {
  description = "List of starting URLs for the scanner to crawl."
  type        = list(string)
}

variable "max_qps" {
  description = "Maximum QPS during scanning (5 to 20)."
  type        = number
  default     = 15
}

variable "user_agent" {
  description = "Browser user agent used during crawling."
  type        = string
  default     = "CHROME_LINUX"
}

variable "export_to_scc" {
  description = "Export findings to Security Command Center (ENABLED or DISABLED)."
  type        = string
  default     = "ENABLED"
}

variable "blacklist_patterns" {
  description = "Optional list of excluded URL patterns."
  type        = list(string)
  default     = []
}

variable "schedule_interval_days" {
  description = "Optional recurring scan interval in days. Null disables scheduled runs."
  type        = number
  default     = null
}
