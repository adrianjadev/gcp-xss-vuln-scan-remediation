resource "google_compute_instance" "xss_demo_vm" {
  project      = var.project_id
  name         = var.vm_name
  machine_type = var.machine_type
  zone         = var.zone
  tags         = var.network_tags
  labels       = var.labels

  boot_disk {
    initialize_params {
      image = var.boot_disk_image
      size  = 10
      type  = "pd-balanced"
    }
  }

  network_interface {
    network    = var.subnetwork == null ? var.network : null
    subnetwork = var.subnetwork

    access_config {
      nat_ip = var.external_ip
    }
  }

  # Intentionally omits the `service_account` block (matching `--no-service-account --no-scopes`)
  # so a compromised web app cannot mint GCP IAM tokens via the GCE metadata server.

  # Using metadata_startup_script (ForceNew) ensures toggling `remediate_xss` replaces and
  # rehydrates the VM cleanly while preserving the static IP and ScanConfig.
  metadata_startup_script = templatefile("${path.module}/templates/startup.sh.tftpl", {
    app_archive_url = var.app_archive_url
    remediate_xss   = tostring(var.remediate_xss)
    app_port        = var.app_port
  })

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  allow_stopping_for_update = true
}
