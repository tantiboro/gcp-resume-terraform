# his Terraform configuration deploys a serverless API on Google Cloud Platform.
# It consists of a Cloud Function that acts as the backend logic (e.g., a visitor counter)
# and an API Gateway that provides a public HTTPS endpoint for the function.

# ------------------------------------------------------------------------------------
# Section 1: Project Setup and API Enablement
# ------------------------------------------------------------------------------------

# Data source to get project details, like the project number, which is
# needed for constructing service account names for IAM policies.
data "google_project" "project" {
  project_id = var.gcp_project_id
}

# A list of the Google Cloud services required for this infrastructure.
locals {
  gcp_services = [
    "firestore.googleapis.com",
    "cloudfunctions.googleapis.com",
    "apigateway.googleapis.com",
    "run.googleapis.com",
  ]
}

# Enable all necessary Google Cloud services using a single resource block.
# Using for_each makes it easy to add or remove services in the future.
resource "google_project_service" "apis" {
  for_each = toset(local.gcp_services)
  project  = var.gcp_project_id
  service  = each.key

  # This prevents Terraform from disabling APIs when the infrastructure is destroyed.
  # Set to 'true' if you want to clean up enabled APIs as well.
  disable_on_destroy = false
}

# <<< CHANGED: ADDED THIS RESOURCE >>>
# This sleep resource forces Terraform to wait 60 seconds after the API Gateway
# service is enabled. This is a pragmatic workaround for the GCP delay in
# creating the service identity (service account) for the API.
resource "time_sleep" "wait_for_api_service_identity" {
  create_duration = "60s" # 60-second delay

  # This sleep only runs when the API Gateway service is first enabled.
  triggers = {
    api_enabled = google_project_service.apis["apigateway.googleapis.com"].id
  }
}

# ------------------------------------------------------------------------------------
# Section 2: Service Account and IAM Permissions
#
# A dedicated service account is created for the Cloud Function to follow the
# principle of least privilege.
# ------------------------------------------------------------------------------------

resource "google_service_account" "function_sa" {
  project      = var.gcp_project_id
  account_id   = "sa-visitor-function"
  display_name = "Service Account for Visitor Counter Function"
}

# Grant the function's service account the 'Datastore User' role, allowing it to
# read from and write to the Firestore database.
resource "google_project_iam_member" "firestore_access" {
  project = var.gcp_project_id
  role    = "roles/datastore.user"
  member  = "serviceAccount:${google_service_account.function_sa.email}"
}

# ------------------------------------------------------------------------------------
# Section 3: Cloud Function Source Code Packaging
#
# The Python source code for the function is zipped and uploaded to a
# Google Cloud Storage bucket.
# ------------------------------------------------------------------------------------

data "archive_file" "source" {
  type        = "zip"
  source_dir  = "${path.module}/api" # Assumes source code is in the 'api' subdirectory
  output_path = "${path.module}/source.zip"
}

resource "google_storage_bucket_object" "source_archive" {
  name   = "source.zip"
  bucket = var.gcs_bucket_terraform_state
  source = data.archive_file.source.output_path
}

# ------------------------------------------------------------------------------------
# Section 4: Cloud Function (2nd Gen)
#
# This defines the serverless function that will execute our backend logic.
# ------------------------------------------------------------------------------------

resource "google_cloudfunctions2_function" "visitor_counter" {
  project  = var.gcp_project_id
  name     = "visitor-counter-function"
  location = var.gcp_region

  build_config {
    runtime     = "python311"
    entry_point = "visitor_counter" # This must match the function name in your Python code
    source {
      storage_source {
        bucket = var.gcs_bucket_terraform_state
        object = google_storage_bucket_object.source_archive.name
      }
    }
  }

  service_config {
    max_instance_count    = 1
    available_memory      = "256Mi"
    timeout_seconds       = 60
    # Restrict ingress to internal traffic only. The API Gateway will be the only
    # service allowed to invoke this function.
    ingress_settings      = "ALLOW_INTERNAL_ONLY"
    service_account_email = google_service_account.function_sa.email
  }

  # Ensure the necessary APIs are enabled, the service account has permissions,
  # and the source code is uploaded before creating the function.
  depends_on = [
    google_project_service.apis,
    google_project_iam_member.firestore_access,
    google_storage_bucket_object.source_archive,
  ]
}

# ------------------------------------------------------------------------------------
# Section 5: API Gateway
#
# This creates the public-facing API endpoint that routes requests to the
# private Cloud Function.
# ------------------------------------------------------------------------------------

# This resource waits for the API Gateway service to create its service identity
# (a special service account). This is a reliable way to ensure the API is fully
# enabled before proceeding.

resource "google_api_gateway_api" "api" {
  provider = google-beta
  project  = var.gcp_project_id
  api_id   = "resume-api"
  depends_on = [
    google_project_service_identity.apigateway_sa
  ]
}

resource "google_api_gateway_api_config" "api_config" {
  provider      = google-beta
  project       = var.gcp_project_id
  api           = google_api_gateway_api.api.api_id
  api_config_id = "resume-api-config"

  openapi_documents {
    document {
      path     = "spec.yaml"
      contents = base64encode(templatefile("${path.module}/api-spec.yaml.tpl", {
        function_url = google_cloudfunctions2_function.visitor_counter.service_config[0].uri
      }))
    }
  }

  # This lifecycle rule prevents downtime by ensuring a new API config is created
  # before the old one is destroyed during an update.
  lifecycle {
    create_before_destroy = true
  }
}

resource "google_api_gateway_gateway" "gateway" {
  provider   = google-beta
  project    = var.gcp_project_id
  api_config = google_api_gateway_api_config.api_config.id
  gateway_id = "resume-gateway"
  region     = var.gcp_region
}

# <<< CHANGED: REMOVED THE time_sleep.wait_for_iam_propagation RESOURCE >>>
# The 60-second sleep added earlier is usually sufficient to handle all
# propagation delays, so this separate sleep is no longer needed.

# <<< CHANGED: REMOVED THE INVALID DATA SOURCE >>>
# data "google_project_service_identity" "apigateway_sa_data" { ... }

# ------------------------------------------------------------------------------------
# Section 6: Grant API Gateway Permission to Invoke Cloud Function
# ------------------------------------------------------------------------------------

# This resource creates the service identity
  resource "google_project_service_identity" "apigateway_sa" {
  # Base the count on the variable
  count   = var.enable_api_gateway ? 1 : 0

  provider = google-beta
  project  = var.gcp_project_id
  service  = "apigateway.googleapis.com"

  # This is the new block:
  # It forces this resource to wait until the 60-second sleep is over.
  depends_on = [
    time_sleep.wait_for_api_service_identity
  ]
}

# This is your resource from line 212
  resource "google_cloudfunctions2_function_iam_member" "invoker" {
  # Base the count on the SAME variable
  count = var.enable_api_gateway ? 1 : 0

  project  = google_cloudfunctions2_function.visitor_counter.project
  location = google_cloudfunctions2_function.visitor_counter.location
  cloud_function = google_cloudfunctions2_function.visitor_counter.name
  role     = "roles/cloudfunctions.invoker"
  
  # Now, you must use the count index [0] to reference the email.
  # Terraform understands this dependency and will wait for
  # "apigateway_sa[0]" to be created before trying to create "invoker[0]".
  member   = "serviceAccount:${google_project_service_identity.apigateway_sa[0].email}"
}