output "repository_name" {
  value = aws_ecr_repository.app.name
}

output "repository_url" {
  value = aws_ecr_repository.app.repository_url
}

output "registry_url" {
  value = local.registry_url
}

output "frontend_image_uri" {
  value      = "${aws_ecr_repository.app.repository_url}:frontend-latest"
  depends_on = [null_resource.push_images]
}

output "backend_image_uri" {
  value      = "${aws_ecr_repository.app.repository_url}:backend-latest"
  depends_on = [null_resource.push_images]
}
