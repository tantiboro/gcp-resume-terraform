resource "google_storage_bucket" "resume_bucket" {
  name          = var.resume_bucket_name
  location      = "US"
  force_destroy = true # Useful for dev, be careful in prod

  website {
    main_page_suffix = "index.html"
    not_found_page   = "404.html"
  }
}

# Make the bucket publicly readable
resource "google_storage_bucket_iam_member" "public_viewer" {
  bucket = google_storage_bucket.resume_bucket.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}