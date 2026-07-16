output "vpc_id" { value = module.network.vpc_id }

# output "ec2_public_ips" { value = module.compute.instance_ips }

output "rds_endpoint" {
  value = module.database.db_endpoint
}

output "rds_address" {
  value = module.database.db_address
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "frontend_image_uri" {
  value = module.ecr.frontend_image_uri
}

output "backend_image_uri" {
  value = module.ecr.backend_image_uri
}

output "artifacts_bucket_name" {
  value       = aws_s3_bucket.artifacts.bucket
  description = "Bucket S3 con artefactos usados por las EC2"
}

output "stress_scripts_s3_prefix" {
  value       = local.stress_scripts_prefix
  description = "Prefijo S3 donde quedan los scripts de test de carga"
}

output "alb_dns_name" {
  value       = module.alb.alb_dns_name
  description = "DNS del balanceador de carga"
}

output "alb_https_listener_arn" {
  value       = module.alb.https_listener_arn
  description = "ARN del listener HTTPS del ALB cuando se configura un certificado ACM"
}

output "id_grupo_seguridad_ec2" {
  value = module.security.ec2_sg_id
}

output "launch_template_id" {
  value       = module.launch_template.launch_template_id
  description = "ID de la plantilla de lanzamiento"
}

output "launch_template_name" {
  value       = module.launch_template.launch_template_name
  description = "Nombre de la plantilla de lanzamiento"
}

output "autoscaling_group_name" {
  value       = module.autoscaling.autoscaling_group_name
  description = "Nombre del Auto Scaling Group"
}

output "monitoring_sns_topic_arn" {
  value       = module.monitoring.sns_topic_arn
  description = "ARN del tema SNS usado para alertas de supervision"
}

output "cloudwatch_agent_parameter_name" {
  value       = module.monitoring.cloudwatch_agent_parameter_name
  description = "Nombre del parametro SSM con la configuracion del CloudWatch Agent"
}

output "cloudwatch_dashboard_name" {
  value       = module.monitoring.dashboard_name
  description = "Nombre del dashboard de CloudWatch"
}

output "rds_event_rule_name" {
  value       = module.monitoring.rds_event_rule_name
  description = "Nombre de la regla EventBridge que notifica problemas de RDS"
}

output "ec2_cpu_alarm_name" {
  value       = module.monitoring.ec2_cpu_alarm_name
  description = "Nombre de la alarma CloudWatch de CPU promedio de EC2"
}

output "ec2_memory_alarm_name" {
  value       = module.monitoring.ec2_memory_alarm_name
  description = "Nombre de la alarma CloudWatch de memoria promedio de EC2"
}

output "rds_cpu_alarm_name" {
  value       = module.monitoring.rds_cpu_alarm_name
  description = "Nombre de la alarma CloudWatch de CPU de RDS"
}

output "rds_storage_alarm_name" {
  value       = module.monitoring.rds_storage_alarm_name
  description = "Nombre de la alarma CloudWatch de almacenamiento libre de RDS"
}

output "cpu_alarm_scale_out_policy_arn" {
  value       = module.autoscaling.cpu_alarm_scale_out_policy_arn
  description = "Politica de Auto Scaling ejecutada por la alarma personalizada de CPU"
}

output "backup_vault_name" {
  value       = module.backup.backup_vault_name
  description = "Vault de AWS Backup para recovery points de RDS y EBS"
}

output "backup_plan_id" {
  value       = module.backup.backup_plan_id
  description = "ID del plan de AWS Backup"
}

output "backup_service_role_arn" {
  value       = module.backup.backup_service_role_arn
  description = "Rol existente usado por AWS Backup"
}

output "backup_selections_enabled" {
  value       = module.backup.backup_selections_enabled
  description = "Indica si Terraform intenta asociar RDS/EBS al plan de AWS Backup"
}

output "backup_ec2_selection_id" {
  value       = module.backup.ec2_selection_id
  description = "ID de la seleccion de instancias EC2 en AWS Backup"
}

output "cloudtrail_name" {
  value       = module.cloudtrail.trail_name
  description = "Nombre del trail de CloudTrail"
}

output "cloudtrail_logs_bucket" {
  value       = module.cloudtrail.logs_bucket_name
  description = "Bucket S3 con los logs de CloudTrail"
}
