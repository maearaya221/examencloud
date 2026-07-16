variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "enable_network" { type = bool }
variable "enable_nat_gateway" { type = bool }
variable "enable_compute" { type = bool }
variable "create_db" { type = bool }

variable "project_name" { type = string }
variable "vpc_cidr" { type = string }

variable "ecr_repository_name" {
  type        = string
  description = "Nombre del repositorio ECR para las imagenes Docker de tienda-tech."
  default     = "tienda-tech"
}

variable "key_name" {
  type = string
}

variable "pem_private_key_path" {
  type = string
}

variable "ec2_instance_profile_name" {
  type        = string
  description = "Instance profile existente para las EC2. En AWS Academy/Learner Lab normalmente es LabInstanceProfile, asociado a LabRole."
  default     = "LabInstanceProfile"
}

variable "enable_alb" {
  type    = bool
  default = false
}

variable "enable_autoscaling" {
  type    = bool
  default = false
}

variable "ami_config" {
  type = object({
    most_recent = bool
    owners      = list(string)
    filters = list(object({
      name   = string
      values = list(string)
    }))
  })
}

variable "alb_config" {
  type = object({
    name                = string
    internal            = bool
    listener_port       = number
    target_port         = number
    protocol            = string
    target_protocol     = string
    health_check_path   = optional(string, "/")
    https_listener_port = optional(number, 443)
    certificate_arn     = optional(string, "")
    ssl_policy          = optional(string, "ELBSecurityPolicy-TLS13-1-2-2021-06")
  })
}

variable "autoscaling_config" {
  type = object({
    min_size                  = number
    max_size                  = number
    desired_capacity          = number
    instance_type             = string
    health_check_type         = string
    health_check_grace_period = number
    cpu_target_value          = optional(number, 70)
  })
}

variable "launch_template_config" {
  type = object({
    name_prefix                          = optional(string, "lt")
    associate_public_ip_address          = optional(bool, false)
    monitoring                           = optional(bool, false)
    ebs_optimized                        = optional(bool, false)
    instance_initiated_shutdown_behavior = optional(string, "terminate")
    root_volume_size                     = optional(number, 50)
    root_volume_type                     = optional(string, "gp3")
    root_volume_encrypted                = optional(bool, true)
    user_data_file                       = optional(string)
    tags                                 = optional(map(string), {})
  })
  default = {}
}

variable "subnets_config" {
  type = map(object({
    az      = string
    net_num = number
    public  = bool
    tier    = optional(string)
  }))
}

variable "instances_config" {
  type = map(object({
    subnet_key = string
    #ami        = string
    type = string
  }))
  default = {}
}

variable "db_config" {
  type = object({
    engine                  = string
    engine_version          = string
    instance_class          = string
    db_name                 = optional(string, "tienda_tecnologica")
    username                = string
    password                = string
    storage                 = number
    storage_type            = optional(string, "gp3")
    storage_encrypted       = optional(bool, true)
    multi_az                = optional(bool, true)
    backup_retention_period = optional(number, 7)
    backup_window           = optional(string, "04:00-05:00")
  })
  sensitive = true
}

variable "enable_monitoring" {
  type        = bool
  description = "Habilita CloudWatch Agent, CloudWatch Logs, alarmas SNS y regla de EventBridge para supervisión."
  default     = false
}

variable "notification_email" {
  type        = string
  description = "Correo que recibirá las notificaciones SNS de CloudWatch y EventBridge."
  default     = ""
}

variable "cloudwatch_log_retention_days" {
  type        = number
  description = "Días de retención para los grupos de logs creados por CloudWatch."
  default     = 14
}

variable "cloudwatch_ec2_cpu_alarm_threshold" {
  type        = number
  description = "Umbral de CPU promedio del Auto Scaling Group para alarma CloudWatch de EC2."
  default     = 70
}

variable "cloudwatch_ec2_memory_alarm_threshold" {
  type        = number
  description = "Umbral de memoria promedio del Auto Scaling Group para alarma CloudWatch de EC2."
  default     = 75
}

variable "cloudwatch_rds_cpu_alarm_threshold" {
  type        = number
  description = "Umbral de CPU de RDS para alarma CloudWatch."
  default     = 70
}

variable "cloudwatch_rds_free_storage_threshold_bytes" {
  type        = number
  description = "Umbral minimo de almacenamiento libre de RDS en bytes."
  default     = 10737418240
}

variable "enable_backup" {
  type        = bool
  description = "Habilita AWS Backup para RDS y volumenes EBS."
  default     = false
}

variable "backup_retention_days" {
  type        = number
  description = "Dias de retencion de los recovery points de AWS Backup."
  default     = 7
}

variable "backup_schedule_expression" {
  type        = string
  description = "Expresion cron/rate de AWS Backup en UTC."
  default     = "cron(0 5 * * ? *)"
}

variable "backup_service_role_arn" {
  type        = string
  description = "ARN de un rol existente para AWS Backup. Si queda vacio, se usa LabRole del laboratorio."
  default     = ""
}

variable "enable_backup_selections" {
  type        = bool
  description = "Asocia RDS y volumenes EBS al plan de AWS Backup. Requiere que el rol indicado pueda pasarse a AWS Backup."
  default     = false
}

variable "enable_ec2_backup_selection" {
  type        = bool
  description = "Asocia las instancias EC2 etiquetadas al plan de AWS Backup."
  default     = true
}

variable "enable_cloudtrail" {
  type        = bool
  description = "Habilita el trail de CloudTrail multi-region con logs en S3 y CloudWatch Logs."
  default     = true
}

variable "student_name" {
  type        = string
  description = "Nombre del estudiante, usado como tag Owner en todos los recursos."
  default     = ""
}
