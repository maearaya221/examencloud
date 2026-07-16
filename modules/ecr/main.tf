locals {
  repository_name = lower(var.repository_name)
  registry_url    = split("/", aws_ecr_repository.app.repository_url)[0]
}

resource "aws_ecr_repository" "app" {
  name                 = local.repository_name
  image_tag_mutability = "MUTABLE"
  force_delete         = var.force_delete

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name      = local.repository_name
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep the last 10 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 10
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

resource "null_resource" "push_images" {
  triggers = {
    repository_url = aws_ecr_repository.app.repository_url
    frontend_hash  = var.frontend_source_hash
    backend_hash   = var.backend_source_hash
    aws_region     = var.aws_region
  }

  provisioner "local-exec" {
    interpreter = ["PowerShell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command"]
    command     = <<-EOT
      $ErrorActionPreference = "Stop"

      $RepoUrl = "${aws_ecr_repository.app.repository_url}"
      $Registry = "${local.registry_url}"
      $FrontendImage = $RepoUrl + ":frontend-latest"
      $BackendImage = $RepoUrl + ":backend-latest"

      function Invoke-Native {
        param([scriptblock]$Command)
        & $Command
        if ($LASTEXITCODE -ne 0) {
          exit $LASTEXITCODE
        }
      }

      Invoke-Native { aws sts get-caller-identity --output text }

      docker logout $Registry 2>$null | Out-Null

      $RegistryId = $Registry.Split(".")[0]
      $AuthJson = aws ecr get-authorization-token --registry-ids $RegistryId --region "${var.aws_region}" --output json
      if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($AuthJson)) {
        Write-Error "No se pudo obtener token de ECR. Refresca las credenciales temporales del laboratorio AWS."
        exit 1
      }

      $Auth = ($AuthJson | ConvertFrom-Json).authorizationData[0]
      $DecodedToken = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($Auth.authorizationToken))
      $TokenSeparator = $DecodedToken.IndexOf(":")
      if ($TokenSeparator -lt 0) {
        Write-Error "El token de ECR no tiene el formato esperado."
        exit 1
      }

      $Password = $DecodedToken.Substring($TokenSeparator + 1)
      Invoke-Native { docker login --username AWS --password $Password $Auth.proxyEndpoint }

      Invoke-Native { docker build --pull -t $FrontendImage "${var.frontend_context_path}" }
      Invoke-Native { docker build --pull -t $BackendImage "${var.backend_context_path}" }

      Invoke-Native { docker push $FrontendImage }
      Invoke-Native { docker push $BackendImage }
    EOT
  }

  depends_on = [aws_ecr_repository.app]
}
