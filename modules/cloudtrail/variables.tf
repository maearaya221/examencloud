variable "enable_cloudtrail" {
  description = "Habilita o deshabilita el trail de CloudTrail"
  type        = bool
  default     = true
}

variable "project_name_normalized" {
  description = "Nombre del proyecto normalizado (minusculas, sin espacios) usado para nombrar recursos"
  type        = string
}

variable "aws_region" {
  description = "Region de AWS"
  type        = string
}

variable "tags" {
  description = "Tags estandar aplicados a todos los recursos del modulo"
  type        = map(string)
  default     = {}
}
