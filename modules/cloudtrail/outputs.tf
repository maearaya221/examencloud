output "trail_name" {
  value       = var.enable_cloudtrail ? aws_cloudtrail.main[0].name : null
  description = "Nombre del trail de CloudTrail"
}

output "trail_arn" {
  value       = var.enable_cloudtrail ? aws_cloudtrail.main[0].arn : null
  description = "ARN del trail de CloudTrail"
}

output "logs_bucket_name" {
  value       = var.enable_cloudtrail ? aws_s3_bucket.cloudtrail_logs[0].bucket : null
  description = "Bucket S3 donde CloudTrail almacena los logs"
}

output "log_group_name" {
  value       = var.enable_cloudtrail ? aws_cloudwatch_log_group.cloudtrail[0].name : null
  description = "Log group de CloudWatch donde se replican los eventos de CloudTrail"
}
