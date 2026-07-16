data "aws_caller_identity" "current" {}

locals {
  normalized_project_name = trim(replace(lower(var.project_name), "/[^a-z0-9-]/", "-"), "-")

  frontend_dir = "${path.root}/tienda-vehiculos-EC2/tienda-vehiculos-frontend"
  backend_dir  = "${path.root}/tienda-vehiculos-EC2/tienda-vehiculos-backend"
  stress_dir   = "${path.root}/tienda-vehiculos-EC2/stress_ec2_rds"

  frontend_files = sort(fileset(local.frontend_dir, "**"))
  backend_files  = sort(fileset(local.backend_dir, "**"))
  stress_files   = sort(fileset(local.stress_dir, "*.sh"))

  frontend_source_hash = sha1(join("", [
    for file_name in local.frontend_files :
    "${file_name}:${filesha1("${local.frontend_dir}/${file_name}")}"
  ]))

  backend_source_hash = sha1(join("", [
    for file_name in local.backend_files :
    "${file_name}:${filesha1("${local.backend_dir}/${file_name}")}"
  ]))

  stress_scripts_hash = sha1(join("", [
    for file_name in local.stress_files :
    "${file_name}:${filesha1("${local.stress_dir}/${file_name}")}"
  ]))

  artifacts_bucket_name = "${local.normalized_project_name}-${data.aws_caller_identity.current.account_id}-${var.aws_region}-artifacts"
  stress_scripts_prefix = "stress_ec2_rds"
  stress_script_paths = {
    for file_name in local.stress_files :
    file_name => "${local.stress_dir}/${file_name}"
  }

  app_user_data = templatefile("${path.root}/userdata/app-bootstrap.sh.tftpl", {
    aws_region            = var.aws_region
    ecr_registry_url      = module.ecr.registry_url
    ecr_repository_url    = module.ecr.repository_url
    db_host               = module.database.db_address
    db_port               = module.database.db_port
    db_user               = var.db_config.username
    db_password_b64       = base64encode(var.db_config.password)
    db_name               = var.db_config.db_name
    compose_content       = file("${path.root}/tienda-vehiculos-EC2/docker-compose.yml")
    init_sql              = file("${path.root}/tienda-vehiculos-EC2/tienda-vehiculos-db/init.sql")
    stress_scripts_bucket = aws_s3_bucket.artifacts.bucket
    stress_scripts_prefix = local.stress_scripts_prefix
    stress_scripts_hash   = local.stress_scripts_hash
  })
}

resource "aws_s3_bucket" "artifacts" {
  bucket        = local.artifacts_bucket_name
  force_destroy = true

  tags = {
    Name      = local.artifacts_bucket_name
    Project   = var.project_name
    project   = var.project_name
    ManagedBy = "Terraform"
  }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "stress_scripts" {
  for_each = local.stress_script_paths

  bucket       = aws_s3_bucket.artifacts.id
  key          = "${local.stress_scripts_prefix}/${each.key}"
  source       = each.value
  etag         = filemd5(each.value)
  content_type = "text/x-shellscript"
}

module "network" {
  source             = "./modules/network"
  enable_network     = var.enable_network
  enable_nat_gateway = var.enable_nat_gateway
  vpc_cidr           = var.vpc_cidr
  project_name       = var.project_name
  subnets_config     = var.subnets_config
}

module "keypair" {
  source           = "./modules/keypair"
  key_name         = var.key_name
  private_key_path = abspath("${path.root}/${var.pem_private_key_path}")
}

module "security" {
  source       = "./modules/security"
  project_name = var.project_name
  vpc_id       = module.network.vpc_id
}

module "ecr" {
  source = "./modules/ecr"

  project_name          = var.project_name
  repository_name       = var.ecr_repository_name
  aws_region            = var.aws_region
  frontend_context_path = abspath(local.frontend_dir)
  backend_context_path  = abspath(local.backend_dir)
  frontend_source_hash  = local.frontend_source_hash
  backend_source_hash   = local.backend_source_hash
}

module "ami" {
  source     = "./modules/ami"
  ami_config = var.ami_config
}

module "launch_template" {
  source                               = "./modules/launch_template"
  project_name                         = var.project_name
  name_prefix                          = var.launch_template_config.name_prefix
  ami_id                               = module.ami.ami_id
  instance_type                        = var.autoscaling_config.instance_type
  key_name                             = module.keypair.key_name
  security_group_ids                   = [module.security.ec2_sg_id]
  iam_instance_profile_name            = var.ec2_instance_profile_name
  associate_public_ip_address          = var.launch_template_config.associate_public_ip_address
  monitoring                           = var.launch_template_config.monitoring
  ebs_optimized                        = var.launch_template_config.ebs_optimized
  instance_initiated_shutdown_behavior = var.launch_template_config.instance_initiated_shutdown_behavior
  root_device_name                     = module.ami.root_device_name
  root_volume_size                     = var.launch_template_config.root_volume_size
  root_volume_type                     = var.launch_template_config.root_volume_type
  root_volume_encrypted                = var.launch_template_config.root_volume_encrypted
  user_data                            = local.app_user_data
  user_data_file                       = null
  tags                                 = var.launch_template_config.tags

  depends_on = [
    module.ecr,
    aws_s3_object.stress_scripts
  ]
}

module "alb" {
  source             = "./modules/alb"
  enable_alb         = var.enable_alb
  project_name       = var.project_name
  vpc_id             = module.network.vpc_id
  subnet_ids         = values(module.network.public_subnet_ids)
  security_group_ids = [module.security.alb_sg_id]
  alb_config         = var.alb_config
}

module "autoscaling" {
  source              = "./modules/autoscaling"
  enable_autoscaling  = var.enable_autoscaling
  project_name        = var.project_name
  launch_template_id  = module.launch_template.launch_template_id
  vpc_zone_identifier = values(module.network.app_private_subnet_ids)
  target_group_arns   = [module.alb.target_group_arn]
  autoscaling_config  = var.autoscaling_config
}

module "database" {
  source            = "./modules/database"
  create_db         = var.create_db
  project_name      = var.project_name
  db_config         = var.db_config
  subnet_ids        = values(module.network.db_private_subnet_ids)
  security_group_id = module.security.db_sg_id
}

module "monitoring" {
  source = "./modules/monitoring"

  enable_monitoring                = var.enable_monitoring
  project_name                     = var.project_name
  aws_region                       = var.aws_region
  notification_email               = var.notification_email
  log_retention_days               = var.cloudwatch_log_retention_days
  ssm_target_tag_key               = "Project"
  ssm_target_tag_value             = var.project_name
  rds_db_identifier                = module.database.db_identifier
  autoscaling_group_name           = module.autoscaling.autoscaling_group_name
  ec2_cpu_alarm_threshold          = var.cloudwatch_ec2_cpu_alarm_threshold
  ec2_memory_alarm_threshold       = var.cloudwatch_ec2_memory_alarm_threshold
  rds_cpu_alarm_threshold          = var.cloudwatch_rds_cpu_alarm_threshold
  rds_free_storage_threshold_bytes = var.cloudwatch_rds_free_storage_threshold_bytes
  autoscaling_scale_out_policy_arn = module.autoscaling.cpu_alarm_scale_out_policy_arn

  depends_on = [
    module.autoscaling,
    module.database
  ]
}

module "backup" {
  source = "./modules/backup"

  enable_backup               = var.enable_backup
  project_name                = var.project_name
  aws_region                  = var.aws_region
  backup_retention_days       = var.backup_retention_days
  backup_schedule_expression  = var.backup_schedule_expression
  backup_service_role_arn     = var.backup_service_role_arn
  enable_backup_selections    = var.enable_backup_selections
  enable_rds_backup_selection = var.create_db
  enable_ec2_backup_selection = var.enable_ec2_backup_selection
  rds_db_arn                  = module.database.db_arn
  depends_on = [
    module.autoscaling,
    module.database
  ]
}

module "cloudtrail" {
  source = "./modules/cloudtrail"

  enable_cloudtrail       = var.enable_cloudtrail
  project_name_normalized = local.normalized_project_name
  aws_region               = var.aws_region

  tags = {
    Project   = var.project_name
    project   = var.project_name
    Owner     = var.student_name
    ManagedBy = "Terraform"
  }
}
