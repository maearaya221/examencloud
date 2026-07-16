variable "enable_monitoring" {
  type        = bool
  description = "Habilita los recursos de supervisión."
  default     = true
}

variable "project_name" {
  type        = string
  description = "Nombre del proyecto."
}

variable "aws_region" {
  type        = string
  description = "Region de AWS para el dashboard de CloudWatch."
}

variable "notification_email" {
  type        = string
  description = "Correo para suscripción SNS."
  default     = ""
}

variable "log_retention_days" {
  type        = number
  description = "Días de retención para CloudWatch Logs."
  default     = 14
}

variable "ssm_target_tag_key" {
  type        = string
  description = "Tag usado para seleccionar instancias administradas por SSM."
  default     = "Project"
}

variable "ssm_target_tag_value" {
  type        = string
  description = "Valor del tag usado para seleccionar instancias administradas por SSM."
}

variable "rds_db_identifier" {
  type        = string
  description = "Identificador de la instancia RDS que se supervisará con EventBridge."
  default     = ""
}

variable "rds_event_categories" {
  type        = list(string)
  description = "Categorías de eventos RDS que deben disparar notificaciones."
  default     = ["failure", "failover", "low storage", "availability"]
}

variable "autoscaling_group_name" {
  type        = string
  description = "Nombre del Auto Scaling Group usado para alarmas de CPU de EC2."
  default     = ""
}

variable "ec2_cpu_alarm_threshold" {
  type        = number
  description = "Umbral de CPU promedio del Auto Scaling Group para alarma CloudWatch."
  default     = 70
}

variable "ec2_memory_alarm_threshold" {
  type        = number
  description = "Umbral de memoria promedio del Auto Scaling Group para alarma CloudWatch."
  default     = 75
}

variable "rds_cpu_alarm_threshold" {
  type        = number
  description = "Umbral de CPU de RDS para alarma CloudWatch."
  default     = 70
}

variable "rds_free_storage_threshold_bytes" {
  type        = number
  description = "Umbral minimo de almacenamiento libre de RDS en bytes."
  default     = 10737418240
}

variable "autoscaling_scale_out_policy_arn" {
  type        = string
  description = "ARN de la politica de Auto Scaling que se ejecuta cuando la alarma personalizada de CPU entra en ALARM."
  default     = ""
}
