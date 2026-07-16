output "db_endpoint" {
  value = one(aws_db_instance.mysql[*].endpoint)
}

output "db_address" {
  value = one(aws_db_instance.mysql[*].address)
}

output "db_port" {
  value = one(aws_db_instance.mysql[*].port)
}

output "db_identifier" {
  value = coalesce(try(one(aws_db_instance.mysql[*].identifier), null), "")
}

output "db_arn" {
  value = coalesce(try(one(aws_db_instance.mysql[*].arn), null), "")
}

output "db_subnet_group_id" {
  value = one(aws_db_subnet_group.main[*].id)
}
