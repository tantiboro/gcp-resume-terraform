gcp_project_id             = "tanti-gcp-resume-challenge"
domain_name                = "resume.tantiboro.net"
dns_managed_zone_name      = "tantiboro-net-zone"
root_domain_name           = "tantiboro.net." # Note the trailing dot!
resume_bucket_name         = "tanti-resume-website-2025"
gcs_bucket_terraform_state = "tanti-terraform-state-bucket"

# No need to define gcp_region here since it has a default value in variables.tf