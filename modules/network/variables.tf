variable "vpc_cidr" {}
variable "project_name" {}

variable "subnets_config" {
  type = map(object({
    az      = string
    net_num = number
    public  = bool
    tier    = optional(string)
  }))
}

variable "enable_network" {
  type    = bool
  default = true
}

variable "enable_nat_gateway" {
  type    = bool
  default = true
}
