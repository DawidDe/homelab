resource "aws_s3_bucket" "nextcloud" {
    bucket = "nextcloud"
}

output "nextcloud_bucket_name" {
    value = aws_s3_bucket.nextcloud.bucket
}