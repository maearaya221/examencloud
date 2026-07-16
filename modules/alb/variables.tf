variable "project_name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "security_group_ids" {
  type = list(string)
}

variable "enable_alb" {
  type    = bool
  default = true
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
