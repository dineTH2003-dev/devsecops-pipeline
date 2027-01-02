output "state_bucket" {
  description = "Bucket that holds the Terraform state."
  value       = aws_s3_bucket.state.id
}

output "repository_url" {
  description = "ECR repository for the service image."
  value       = aws_ecr_repository.service.repository_url
}

output "publisher_role_arn" {
  description = "Role that the release workflow assumes."
  value       = aws_iam_role.publisher.arn
}
