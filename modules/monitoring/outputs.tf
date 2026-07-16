output "sns_topic_arn" {
  value = try(aws_sns_topic.monitoring[0].arn, null)
}

output "cloudwatch_agent_parameter_name" {
  value = try(aws_ssm_parameter.cloudwatch_agent_config[0].name, null)
}

output "http_access_log_group_name" {
  value = try(aws_cloudwatch_log_group.http_access[0].name, null)
}

output "event_rule_name" {
  value = try(aws_cloudwatch_event_rule.ec2_stopped_terminated[0].name, null)
}

output "rds_event_rule_name" {
  value = try(aws_cloudwatch_event_rule.rds_problem[0].name, null)
}

output "ec2_cpu_alarm_name" {
  value = try(aws_cloudwatch_metric_alarm.ec2_cpu_high[0].alarm_name, null)
}

output "ec2_memory_alarm_name" {
  value = try(aws_cloudwatch_metric_alarm.ec2_memory_high[0].alarm_name, null)
}

output "rds_cpu_alarm_name" {
  value = try(aws_cloudwatch_metric_alarm.rds_cpu_high[0].alarm_name, null)
}

output "rds_storage_alarm_name" {
  value = try(aws_cloudwatch_metric_alarm.rds_free_storage_low[0].alarm_name, null)
}

output "dashboard_name" {
  value = try(aws_cloudwatch_dashboard.main[0].dashboard_name, null)
}
