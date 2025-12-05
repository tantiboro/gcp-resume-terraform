# for external DNS, delete 7 and 8
# 1. Reserve a static global IP address for the load balancer.
resource "google_compute_global_address" "website_ip" {
  project = var.gcp_project_id
  name    = "resume-website-static-ip"
}

# 2. Create a Google-managed SSL certificate for your custom domain.
# GCP will automatically provision and renew this certificate.
resource "google_compute_managed_ssl_certificate" "website_cert" {
  project = var.gcp_project_id
  name    = "resume-website-cert"
  managed {
    domains = [var.domain_name]
  }
}

# 3. Create the backend for the load balancer.
# This points to the GCS bucket where your resume files are stored.
resource "google_compute_backend_bucket" "website_backend" {
  project     = var.gcp_project_id
  name        = "resume-website-backend-bucket"
  description = "Backend bucket for the resume website"
  bucket_name = var.resume_bucket_name
  enable_cdn  = true # Enable Cloud CDN for faster content delivery
}

# 4. Create a URL map to route all incoming requests to the backend bucket.
resource "google_compute_url_map" "website_map" {
  project         = var.gcp_project_id
  name            = "resume-website-url-map"
  default_service = google_compute_backend_bucket.website_backend.self_link
}

# 5. Create the target HTTPS proxy to route requests to the URL map.
# This proxy uses the SSL certificate to terminate HTTPS traffic.
resource "google_compute_target_https_proxy" "website_proxy" {
  project          = var.gcp_project_id
  name             = "resume-website-https-proxy"
  url_map          = google_compute_url_map.website_map.self_link
  ssl_certificates = [google_compute_managed_ssl_certificate.website_cert.self_link]
}

# 6. Create the global forwarding rule.
# This connects the static IP address and port (443) to the HTTPS proxy.
# This is the entry point for all user traffic.
resource "google_compute_global_forwarding_rule" "https_forwarding_rule" {
  project               = var.gcp_project_id
  name                  = "resume-website-forwarding-rule"
  target                = google_compute_target_https_proxy.website_proxy.self_link
  ip_address            = google_compute_global_address.website_ip.address
  port_range            = "443"
  load_balancing_scheme = "EXTERNAL_MANAGED"
}

/*
# 7. Create a managed zone in Cloud DNS for your domain.
# This will hold the DNS records for yourname.com.
resource "google_dns_managed_zone" "dns_zone" {
  project     = var.gcp_project_id
  name        = var.dns_managed_zone_name
  dns_name    = var.root_domain_name
  description = "DNS zone for my resume website"
  # Set force_destroy to true to allow easy teardown in dev environments.
  # Be cautious with this in production.
  force_destroy = true
}
*/

/*
# 8. Create the 'A' record to point your custom domain to the load balancer's IP.
resource "google_dns_record_set" "website_dns_record" {
  project      = var.gcp_project_id
  name         = "${var.domain_name}." # Terraform requires the trailing dot
  type         = "A"
  ttl          = 300
  managed_zone = google_dns_managed_zone.dns_zone.name
  rrdatas      = [google_compute_global_address.website_ip.address]
}
*/