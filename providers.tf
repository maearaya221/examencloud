terraform {
  required_providers {
    aws  = { source = "hashicorp/aws", version = "~> 6.0" }
    tls  = { source = "hashicorp/tls", version = "~> 4.0" }
    null = { source = "hashicorp/null", version = "~> 3.2" }
  }
  backend "local" {
    path = "terraform.tfstate"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(
      {
        project   = var.project_name
        ManagedBy = "Terraform"
      },
      trimspace(var.notification_email) != "" ? { Contact = var.notification_email } : {},
      trimspace(var.student_name) != "" ? { Owner = var.student_name } : {}
    )
  }
}
