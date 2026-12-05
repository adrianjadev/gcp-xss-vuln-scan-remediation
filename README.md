# GCP Web Security Scanner: XSS Vulnerability Detection & Declarative Remediation

A modular **Terraform** implementation of an end-to-end cloud security vulnerability management workflow on Google Cloud. Based on the Cymbal Bank corporate portal scenario, this repository deploys an isolated Compute Engine workload running a Python Flask web application, configures **Cloud Web Security Scanner** (`google_security_scanner_scan_config`) with **Security Command Center** export, detects a reflected/stored **Cross-Site Scripting (XSS)** vulnerability, and remediates it declaratively via **immutable VM rehydration** (`remediate_xss = true`).

> **Security Warning:** When `remediate_xss = false`, this module intentionally deploys a vulnerable web application reachable on TCP port `8080`. Deploy **only** into an isolated sandbox project, never attach privileged service accounts, and run `terraform destroy` immediately after verification.

---

## Repository Structure

```text
gcp-xss-vuln-scan-remediation/
├── .gitignore                                 # Excludes Terraform state, real .tfvars, and GCP credentials
├── README.md                                  # Architecture diagrams, deep-dive, and deployment guide
├── versions.tf                                # Terraform (>= 1.6) and google / google-beta provider constraints
├── providers.tf                               # Dual provider configuration (google + google-beta)
├── variables.tf                               # Parameterized inputs with validation rules & safe defaults
├── main.tf                                    # Project API enablement and root orchestration of sub-modules
├── outputs.tf                                 # Exposes static IP, app URL, remediation status, and ScanConfig IDs
├── terraform.tfvars.example                   # Sanitized variable template (copy to terraform.tfvars)
├── docs/
│   └── .gitkeep                               # Placeholder for sanitized screenshots / SCC findings evidence
├── examples/
│   └── basic/
│       └── main.tf                            # Minimal consumer example calling the root module
└── modules/
    ├── network/                               # Regional static IP + tag-scoped ingress firewall rules
    │   ├── main.tf                            # google_compute_address & google_compute_firewall (+ optional IAP SSH)
    │   ├── variables.tf                       # Network, port, CIDR, and tag inputs
    │   └── outputs.tf                         # Allocated IPv4 address and self links
    ├── compute/                               # Zero-identity Shielded VM hosting the Flask demo app
    │   ├── main.tf                            # google_compute_instance with ForceNew startup script rehydration
    │   ├── variables.tf                       # VM sizing, image, app archive, and remediate_xss toggle
    │   ├── outputs.tf                         # Instance name, ID, and self link
    │   └── templates/
    │       └── startup.sh.tftpl               # Idempotent bootstrap, XSS HTML-escape patcher, py_compile & systemd
    └── security_scanner/                      # Cloud Web Security Scanner DAST configuration (google-beta)
        ├── main.tf                            # google_security_scanner_scan_config (target_platforms: COMPUTE)
        ├── variables.tf                       # Scan URLs, QPS, user agent, SCC export, and schedule options
        └── outputs.tf                         # ScanConfig resource name & extracted ID for gcloud scan runs
```

---

## Architecture & Workflow

### 1. Cloud Resource Topology

```mermaid
flowchart LR
    subgraph External["External & Operator Plane"]
        Operator["Security Analyst<br/>Terraform CLI / gcloud"]
        Browser["Browser Verification<br/>XSS Payload Test"]
    end

    subgraph GCP["Google Cloud Project"]
        subgraph APIs["Project APIs (google_project_service)"]
            ComputeAPI["compute.googleapis.com"]
            WSSAPI["websecurityscanner.googleapis.com"]
        end

        subgraph ScannerPlane["Managed Security Services"]
            WSS["Cloud Web Security Scanner<br/>google_security_scanner_scan_config<br/>(target_platforms: COMPUTE)"]
            SCC["Security Command Center<br/>Vulnerability Findings"]
        end

        subgraph VPC["VPC Network (default / custom)"]
            StaticIP["Regional Static External IP<br/>google_compute_address"]
            FW["Ingress Firewall Rule<br/>TCP:8080 -> tag: xss-scanner-target"]
            subgraph VM["Compute Engine VM (e2-micro)<br/>No Service Account / No OAuth Scopes"]
                Startup["Startup Script (Rehydratable)<br/>remediate_xss: false -> true"]
                Flask["Cymbal Bank Flask App<br/>systemd :8080"]
            end
        end
    end

    Operator -->|"terraform apply"| APIs
    Operator -->|"terraform apply"| VPC
    Operator -->|"terraform apply"| WSS
    Operator -.->|"gcloud alpha ... scan-runs start"| WSS
    Browser -->|"HTTP :8080<br/>Manual XSS Test"| StaticIP
    WSS -->|"Black-box HTTP Crawl<br/>& XSS Probes :8080"| StaticIP
    StaticIP --> FW
    FW --> Flask
    Startup -->|"Configures & Escapes<br/>app.py"| Flask
    WSS -->|"Exports Findings"| SCC

    classDef external fill:#E8F0FE,stroke:#1A73E8,stroke-width:2px,color:#174EA6
    classDef api fill:#FEF7E0,stroke:#F9AB00,stroke-width:2px,color:#B06000
    classDef security fill:#FCE8E6,stroke:#D93025,stroke-width:2px,color:#A50E0E
    classDef network fill:#E6F4EA,stroke:#1E8E3E,stroke-width:2px,color:#137333
    classDef compute fill:#F3E8FD,stroke:#9334E6,stroke-width:2px,color:#681DA8

    class Operator,Browser external
    class ComputeAPI,WSSAPI api
    class WSS,SCC security
    class StaticIP,FW network
    class Startup,Flask compute
```

### 2. End-to-End DevSecOps Scan, Remediate & Re-Scan Lifecycle

```mermaid
sequenceDiagram
    autonumber
    actor Analyst as Security Analyst
    participant TF as Terraform CLI
    participant GCE as Compute Engine & VPC
    participant WSS as Web Security Scanner
    participant SCC as Security Command Center

    Note over Analyst,GCE: Phase 1 — Deploy Vulnerable Baseline (remediate_xss = false)
    Analyst->>TF: terraform apply (remediate_xss=false)
    TF->>GCE: Enable APIs, reserve Static IP, create Firewall & VM
    GCE-->>GCE: Startup script installs Flask & starts unpatched app.py (:8080)
    TF->>WSS: Create ScanConfig targeting http://<STATIC_IP>:8080

    Note over Analyst,SCC: Phase 2 — Baseline Vulnerability Scan
    Analyst->>WSS: gcloud alpha web-security-scanner scan-runs start
    WSS->>GCE: Crawl & inject XSS payloads on port 8080
    GCE-->>WSS: Reflected unescaped <script> response
    WSS->>SCC: Export XSS Finding (Vulnerable)
    Analyst->>SCC: Inspect XSS finding & remediation guidance

    Note over Analyst,GCE: Phase 3 — Declarative Remediation via VM Rehydration
    Analyst->>TF: terraform apply -var="remediate_xss=true"
    TF->>GCE: Force-replace VM (metadata_startup_script changed)<br/>Retain Static IP & ScanConfig
    GCE-->>GCE: Startup script enables HTML escaping & validates py_compile

    Note over Analyst,SCC: Phase 4 — Verification Re-Scan & Teardown
    Analyst->>WSS: Re-run ScanConfig
    WSS->>GCE: Crawl & inject XSS payloads on port 8080
    GCE-->>WSS: HTML-escaped safe response
    WSS->>SCC: Scan complete — 0 XSS vulnerabilities found
    Analyst->>TF: terraform destroy (clean teardown)
```

---

## What Really Happens Under the Hood

1. **API Activation & Terraform Dependency Graph (DAG):**
   * `google_project_service` activates `compute.googleapis.com` and `websecurityscanner.googleapis.com` before any downstream module executes, enforced via explicit `depends_on` edges.
   * Terraform resolves the implicit resource graph automatically: `google_compute_address` allocates the regional static IP first -> `google_compute_instance` attaches that IP via `access_config.nat_ip` -> `google_security_scanner_scan_config` constructs `starting_urls = ["http://<static_ip>:8080"]` and verifies IP ownership within the same GCP project.
2. **Blast-Radius Containment (Zero Identity on the VM):**
   * By omitting the `service_account` block on `google_compute_instance` (equivalent to `--no-service-account --no-scopes`), the GCE metadata server (`169.254.169.254`) will not issue OAuth access tokens to processes running on the VM. Even if an attacker chains a web vulnerability into remote code execution, they cannot pivot into GCP IAM APIs.
   * Unlike the raw VPC-wide firewall rule in the lab, `google_compute_firewall` uses `target_tags = ["xss-scanner-target"]` so TCP `8080` is opened exclusively on the intended target VM.
3. **Immutable Rehydration vs. In-Place Patching:**
   * In the HashiCorp Google provider, `metadata_startup_script` is a `ForceNew` attribute. Toggling `remediate_xss` from `false` to `true` instructs Terraform to destroy and recreate the VM from a clean Debian image, running the patched bootstrap script and verifying Python syntax (`python3 -m py_compile`) before registering the `systemd` service.
   * Because the regional `google_compute_address` is managed independently in `modules/network`, the static external IP and the Web Security Scanner `ScanConfig` remain untouched during VM replacement.
4. **Black-Box DAST Crawling & XSS Escaping Mechanics:**
   * Cloud Web Security Scanner acts as an external Dynamic Application Security Testing (DAST) engine: it crawls reachable links/forms starting at `http://<STATIC_IP>:8080`, submits benign script-injection probes, and renders pages in a headless browser (`CHROME_LINUX`) to confirm actual script execution—minimizing false positives.
   * When unpatched (`output_string = input_string`), characters such as `<`, `>`, `"`, `'`, and `&` are rendered raw in the HTML DOM, allowing arbitrary `<script>` execution. Enabling the `html_escape_table` transformation encodes those characters into HTML entities (`&lt;`, `&gt;`, etc.), neutralizing the payload into harmless text.

---

## Core Challenges & Pitfalls (Lessons Learned)

1. **`google-beta` Provider & `target_platforms` Default Trap:**
   * `google_security_scanner_scan_config` is only available in the **`google-beta`** provider—attempting to declare it under the GA `google` provider fails during `terraform validate`.
   * If `target_platforms` is omitted, the Web Security Scanner API defaults to `["APP_ENGINE"]`, causing Compute Engine static IP targets to fail validation. Explicitly setting `target_platforms = ["COMPUTE"]` is mandatory.
2. **Declarative Configuration vs. Imperative Scan Execution:**
   * Terraform manages the lifecycle of the **ScanConfig** (what to scan and how), whereas starting a **ScanRun** (`POST /v1/{name}:start`) is a transient, 5–10 minute runtime action that produces asynchronous findings. Keeping scan execution outside Terraform (`gcloud` / CI step) avoids blocking `terraform apply` and prevents state drift.
3. **Startup Script & Package Race Conditions:**
   * In imperative setups, SSHing into a VM immediately after creation often races against `apt-get install python3-flask`, and backgrounding Flask with `nohup` leaves no crash recovery or structured readiness check. Moving installation, tarball extraction, patching, `py_compile` validation, and `systemd` supervision into a single idempotent bootstrap script eliminates race conditions.
4. **API Enablement & Safe Teardown:**
   * Setting `disable_on_destroy = false` on `google_project_service` prevents `terraform destroy` from disabling core APIs like `compute.googleapis.com` that other workloads in the project may depend on.
5. **Public Exposure Hazard:**
   * Web Security Scanner custom scans require the target endpoint to be publicly reachable over the configured port (`0.0.0.0/0` ingress). Always pair intentional DAST testbeds with ephemeral lifecycles, zero VM IAM permissions, and immediate teardown.

---

## Usage & Verification

### Prerequisites

* [Terraform](https://developer.hashicorp.com/terraform/downloads) `>= 1.6.0`
* [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) with `alpha` component installed (for CLI scan execution)
* Authenticated Application Default Credentials with permissions to enable services, manage Compute Engine/VPC resources, and create Web Security Scanner configs:
  ```bash
  gcloud auth application-default login
  ```

### Phase 1: Deploy the Vulnerable Baseline

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set your sandbox project_id

terraform init
terraform plan
terraform apply
```

### Phase 2: Verify the App & Trigger Baseline Scan (Non-Declarative Runtime Steps)

Wait ~60–90 seconds after `terraform apply` for the VM startup script to install Flask and start `cymbal-xss-demo.service`, then verify reachability:

```bash
APP_URL=$(terraform output -raw app_url)
SCAN_CONFIG_NAME=$(terraform output -raw scan_config_name)
PROJECT_ID=$(grep '^project_id' terraform.tfvars | awk -F'"' '{print $2}')

# 1. Confirm HTTP 200
curl -s -o /dev/null -w "%{http_code}\n" "$APP_URL"

# 2. (Optional) Open $APP_URL in your browser and test the benign XSS payload:
#    <script>alert('This is an XSS Injection to demonstrate one of OWASP vulnerabilities')</script>

# 3. Start the Web Security Scanner run via gcloud
gcloud alpha web-security-scanner scan-runs start "$SCAN_CONFIG_NAME" --project="$PROJECT_ID"

# 4. List scan runs and poll until EXECUTION_STATE = FINISHED (typically 5–10 minutes)
gcloud alpha web-security-scanner scan-runs list \
  --scan-config="$SCAN_CONFIG_NAME" \
  --project="$PROJECT_ID"

# 5. Inspect detected XSS findings (replace <SCAN_RUN_ID> with the ID from step 4)
gcloud alpha web-security-scanner scan-runs findings list "<SCAN_RUN_ID>" \
  --scan-config="$SCAN_CONFIG_NAME" \
  --project="$PROJECT_ID"
```

You can also view the exported finding in the Google Cloud Console under **Security > Web Security Scanner** or **Security Command Center > Findings > Vulnerabilities**.

### Phase 3: Remediate Declaratively via VM Rehydration & Re-Scan

```bash
# Rehydrate the VM with HTML output escaping enabled (preserves Static IP & ScanConfig)
terraform apply -var="remediate_xss=true"

# Wait ~60-90 seconds, verify HTTP 200, then trigger the verification scan
curl -s -o /dev/null -w "%{http_code}\n" "$(terraform output -raw app_url)"

gcloud alpha web-security-scanner scan-runs start "$(terraform output -raw scan_config_name)" \
  --project="$PROJECT_ID"
```

Once the second scan completes, confirm `findings list` returns **zero XSS vulnerabilities**.

### Phase 4: Clean Teardown

```bash
terraform destroy
```

---

## Reference

### Inputs (`variables.tf`)

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `project_id` | Google Cloud project ID where resources are provisioned. | `string` | n/a | yes |
| `region` | GCP region for the regional static external IP. | `string` | `"us-central1"` | no |
| `zone` | GCP zone for the Compute Engine VM. | `string` | `"us-central1-a"` | no |
| `network` | VPC network name or `self_link`. | `string` | `"default"` | no |
| `subnetwork` | Optional subnetwork name or `self_link`. | `string` | `null` | no |
| `static_ip_name` | Name of the static external IP resource. | `string` | `"xss-test-ip-address"` | no |
| `firewall_rule_name` | Name of the ingress firewall rule for port `app_port`. | `string` | `"enable-wss-scan"` | no |
| `allowed_source_ranges` | CIDR blocks allowed to reach `app_port`. | `list(string)` | `["0.0.0.0/0"]` | no |
| `enable_iap_ssh` | Create an IAP SSH ingress rule (`35.235.240.0/20`). | `bool` | `false` | no |
| `vm_name` | Compute Engine VM instance name. | `string` | `"xss-test-vm-instance"` | no |
| `machine_type` | Compute Engine machine type. | `string` | `"e2-micro"` | no |
| `boot_disk_image` | OS image family or `self_link` for boot disk. | `string` | `"debian-cloud/debian-12"` | no |
| `app_port` | TCP port the Flask demo app listens on. | `number` | `8080` | no |
| `app_archive_url` | URL of the Flask demo tarball. | `string` | `https://storage.googleapis.com/.../flask_code.tar` | no |
| `remediate_xss` | Toggle HTML escaping remediation in `app.py`. | `bool` | `false` | no |
| `network_tags` | Network tags applied to the VM and firewall target. | `list(string)` | `["xss-scanner-target"]` | no |
| `scan_display_name` | Display name for the Web Security Scanner config. | `string` | `"Cross-Site Scripting scan"` | no |
| `scan_max_qps` | Maximum scanner QPS (`5`–`20`). | `number` | `15` | no |
| `scan_user_agent` | Browser user agent emulated by the scanner. | `string` | `"CHROME_LINUX"` | no |
| `export_to_scc` | Export findings to Security Command Center (`ENABLED` / `DISABLED`). | `string` | `"ENABLED"` | no |
| `scan_schedule_interval_days` | Optional recurring scan interval in days (`null` = manual). | `number` | `null` | no |
| `labels` | Resource labels applied to supporting resources. | `map(string)` | `{environment="sandbox", ...}` | no |

### Outputs (`outputs.tf`)

| Name | Description |
| :--- | :--- |
| `static_ip_address` | Reserved regional static external IPv4 address. |
| `app_url` | Public HTTP URL (`http://<STATIC_IP>:<PORT>`) of the Flask application. |
| `vm_self_link` | Self link of the Compute Engine VM instance. |
| `remediation_status` | Human-readable status indicating whether XSS escaping is active. |
| `scan_config_name` | Full resource name (`projects/{project}/scanConfigs/{id}`) for API/CLI calls. |
| `scan_config_id` | Extracted numeric ScanConfig ID. |
