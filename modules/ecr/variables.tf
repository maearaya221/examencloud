variable "project_name" {
  type        = string
  description = "Project name used for tags."
}

variable "repository_name" {
  type        = string
  description = "ECR repository name."
}

variable "aws_region" {
  type        = string
  description = "AWS region used for ECR login."
}

variable "frontend_context_path" {
  type        = string
  description = "Absolute path to the frontend Docker build context."
}

variable "backend_context_path" {
  type        = string
  description = "Absolute path to the backend Docker build context."
}

variable "frontend_source_hash" {
  type        = string
  description = "Hash that changes when frontend sources change."
}

variable "backend_source_hash" {
  type        = string
  description = "Hash that changes when backend sources change."
}

variable "force_delete" {
  type        = bool
  description = "Delete the repository even if it still contains images."
  default     = true
}
