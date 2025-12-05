variable "gcp_project_id" {
  description = "The GCP project ID to deploy resources into."
  type        = string
}

variable "gcp_region" {
  description = "The primary GCP region for resources."
  type        = string
  default     = "us-east4"
}

variable "resume_bucket_name" {
  description = "The unique name for the GCS bucket hosting the resume."
  type        = string
}

variable "domain_name" {
  description = "The custom domain name for the resume website (e.g., resume.yourname.com)."
  type        = string
}


variable "dns_managed_zone_name" {
  description = "A unique name for the Cloud DNS managed zone (e.g., yourdomain-com)."
  type        = string
}

variable "root_domain_name" {
  description = "The root domain name for the DNS zone (e.g., yourname.com)."
  type        = string
}

variable "gcs_bucket_terraform_state" {
  description = "A bucket to store terraform state files remotely"
  type        = string
}

variable "enable_api_gateway" {
  description = "Set to true to deploy the API Gateway and its permissions."
  type        = bool
  default     = true
}