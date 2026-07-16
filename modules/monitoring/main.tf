data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  normalized_project_name = trim(replace(lower(var.project_name), "/[^a-z0-9-]/", "-"), "-")

  dashboard_name         = "${var.project_name}-dashboard"
  sns_topic_name         = "${local.normalized_project_name}-monitoring-alerts"
  agent_parameter_name   = "Monitor-Web-Server"
  http_access_log_group  = "HttpAccessLog"
  bootstrap_log_group    = "/${local.normalized_project_name}/bootstrap"
  metric_namespace       = "LogMetrics"
  metric_filter_name     = "404Errors"
  event_rule_name        = "Instance_Stopped_Terminated"
  rds_event_rule_name    = "RDS_DB_Problem"
  ec2_cpu_alarm_name     = "${var.project_name}-EC2-CPU-${var.ec2_cpu_alarm_threshold}"
  ec2_memory_alarm_name  = "${var.project_name}-EC2-Memory-${var.ec2_memory_alarm_threshold}"
  rds_cpu_alarm_name     = "${var.project_name}-RDS-CPU-${var.rds_cpu_alarm_threshold}"
  rds_storage_alarm_name = "${var.project_name}-RDS-FreeStorage-Low"
  has_notification_email = trimspace(var.notification_email) != ""
  rds_db_identifier      = coalesce(var.rds_db_identifier, "")
  ec2_cpu_alarm_actions = compact(concat(
    [try(aws_sns_topic.monitoring[0].arn, "")],
    trimspace(var.autoscaling_scale_out_policy_arn) != "" ? [trimspace(var.autoscaling_scale_out_policy_arn)] : []
  ))
  ec2_cpu_alarm_arn     = "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:${local.ec2_cpu_alarm_name}"
  ec2_memory_alarm_arn  = "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:${local.ec2_memory_alarm_name}"
  rds_cpu_alarm_arn     = "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:${local.rds_cpu_alarm_name}"
  rds_storage_alarm_arn = "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:${local.rds_storage_alarm_name}"
  http_404_alarm_arn    = "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:${local.metric_filter_name}"
  dashboard_alarm_arns = compact(concat(
    [local.ec2_cpu_alarm_arn, local.ec2_memory_alarm_arn, local.http_404_alarm_arn],
    trimspace(local.rds_db_identifier) != "" ? [local.rds_cpu_alarm_arn, local.rds_storage_alarm_arn] : []
  ))

  cloudwatch_agent_config = {
    agent = {
      metrics_collection_interval = 60
      run_as_user                 = "root"
    }

    logs = {
      logs_collected = {
        files = {
          collect_list = [
            {
              file_path        = "/var/log/user-data.log"
              log_group_name   = local.bootstrap_log_group
              log_stream_name  = "{instance_id}/user-data"
              timestamp_format = "[%Y-%m-%d %H:%M:%S]"
            },
            {
              file_path       = "/var/lib/docker/containers/*/*.log"
              log_group_name  = local.http_access_log_group
              log_stream_name = "{instance_id}/docker"
            }
          ]
        }
      }
    }

    metrics = {
      namespace = "CWAgent"
      append_dimensions = {
        AutoScalingGroupName = "$${aws:AutoScalingGroupName}"
        ImageId              = "$${aws:ImageId}"
        InstanceId           = "$${aws:InstanceId}"
        InstanceType         = "$${aws:InstanceType}"
      }
      aggregation_dimensions = [["AutoScalingGroupName"]]
      metrics_collected = {
        cpu = {
          measurement = [
            "cpu_usage_idle",
            "cpu_usage_iowait",
            "cpu_usage_user",
            "cpu_usage_system"
          ]
          metrics_collection_interval = 60
          totalcpu                    = false
        }
        disk = {
          measurement = [
            "used_percent",
            "inodes_free"
          ]
          metrics_collection_interval = 60
          resources                   = ["*"]
        }
        diskio = {
          measurement                 = ["io_time"]
          metrics_collection_interval = 60
          resources                   = ["*"]
        }
        mem = {
          measurement                 = ["mem_used_percent"]
          metrics_collection_interval = 60
        }
        swap = {
          measurement                 = ["swap_used_percent"]
          metrics_collection_interval = 60
        }
      }
    }
  }

  dashboard_widgets_base = [
    {
      type   = "text"
      x      = 0
      y      = 0
      width  = 24
      height = 2
      properties = {
        markdown = "# ${var.project_name} - Infraestructura\nVista de Auto Scaling, EC2, RDS, logs y alarmas principales."
      }
    },
    {
      type   = "alarm"
      x      = 0
      y      = 2
      width  = 24
      height = 3
      properties = {
        title  = "Alarmas principales"
        alarms = local.dashboard_alarm_arns
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 5
      width  = 12
      height = 6
      properties = {
        title   = "ASG - CPU promedio EC2"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        stat    = "Average"
        annotations = {
          horizontal = [
            {
              label = "CPU ${var.ec2_cpu_alarm_threshold}%"
              value = var.ec2_cpu_alarm_threshold
            }
          ]
        }
        metrics = [
          ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.autoscaling_group_name, { label = "CPU promedio ASG" }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 12
      y      = 5
      width  = 12
      height = 6
      properties = {
        title   = "ASG - Capacidad"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        stat    = "Average"
        metrics = [
          ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", var.autoscaling_group_name, { label = "Deseada" }],
          [".", "GroupInServiceInstances", ".", ".", { label = "En servicio" }],
          [".", "GroupTotalInstances", ".", ".", { label = "Total" }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 11
      width  = 12
      height = 6
      properties = {
        title   = "Aplicacion - Errores 404"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        stat    = "Sum"
        metrics = [
          [local.metric_namespace, local.metric_filter_name, { label = "404 por minuto" }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 12
      y      = 11
      width  = 12
      height = 6
      properties = {
        title   = "CWAgent - Memoria y disco"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        metrics = [
          [{ expression = "SEARCH('{CWAgent,AutoScalingGroupName,InstanceId,InstanceType,ImageId} MetricName=\"mem_used_percent\" \"${var.autoscaling_group_name}\"', 'Average', 60)", label = "Memoria usada %", id = "mem" }],
          [{ expression = "SEARCH('{CWAgent,AutoScalingGroupName,InstanceId,InstanceType,ImageId,path,fstype,device} MetricName=\"used_percent\" \"${var.autoscaling_group_name}\"', 'Average', 60)", label = "Disco usado %", id = "disk" }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 0
      y      = 17
      width  = 24
      height = 6
      properties = {
        title   = "ASG - Red EC2"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        stat    = "Average"
        metrics = [
          ["AWS/EC2", "NetworkIn", "AutoScalingGroupName", var.autoscaling_group_name, { label = "NetworkIn bytes" }],
          [".", "NetworkOut", ".", ".", { label = "NetworkOut bytes" }]
        ]
      }
    }
  ]

  dashboard_widgets_rds = trimspace(local.rds_db_identifier) != "" ? [
    {
      type   = "metric"
      x      = 0
      y      = 23
      width  = 12
      height = 6
      properties = {
        title   = "RDS - CPU y conexiones"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        stat    = "Average"
        metrics = [
          ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", local.rds_db_identifier, { label = "CPU RDS %" }],
          [".", "DatabaseConnections", ".", ".", { label = "Conexiones" }]
        ]
      }
    },
    {
      type   = "metric"
      x      = 12
      y      = 23
      width  = 12
      height = 6
      properties = {
        title   = "RDS - Memoria y almacenamiento"
        region  = var.aws_region
        view    = "timeSeries"
        stacked = false
        period  = 60
        stat    = "Average"
        metrics = [
          ["AWS/RDS", "FreeableMemory", "DBInstanceIdentifier", local.rds_db_identifier, { label = "Memoria libre bytes" }],
          [".", "FreeStorageSpace", ".", ".", { label = "Storage libre bytes" }]
        ]
      }
    }
  ] : []

  dashboard_body = {
    widgets = concat(local.dashboard_widgets_base, local.dashboard_widgets_rds)
  }
}

resource "aws_cloudwatch_log_group" "http_access" {
  count             = var.enable_monitoring ? 1 : 0
  name              = local.http_access_log_group
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_log_group" "bootstrap" {
  count             = var.enable_monitoring ? 1 : 0
  name              = local.bootstrap_log_group
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_dashboard" "main" {
  count = var.enable_monitoring ? 1 : 0

  dashboard_name = local.dashboard_name
  dashboard_body = jsonencode(local.dashboard_body)
}

resource "aws_ssm_parameter" "cloudwatch_agent_config" {
  count = var.enable_monitoring ? 1 : 0

  name        = local.agent_parameter_name
  description = "Collect application logs and system metrics for ${var.project_name}."
  type        = "String"
  value       = jsonencode(local.cloudwatch_agent_config)
}

resource "aws_ssm_association" "install_cloudwatch_agent" {
  count = var.enable_monitoring ? 1 : 0

  name             = "AWS-ConfigureAWSPackage"
  association_name = "${local.normalized_project_name}-install-cwagent"

  parameters = {
    action  = "Install"
    name    = "AmazonCloudWatchAgent"
    version = "latest"
  }

  targets {
    key    = "tag:${var.ssm_target_tag_key}"
    values = [var.ssm_target_tag_value]
  }
}

resource "aws_ssm_association" "configure_cloudwatch_agent" {
  count = var.enable_monitoring ? 1 : 0

  name             = "AmazonCloudWatch-ManageAgent"
  association_name = "${local.normalized_project_name}-configure-cwagent-${substr(sha1(jsonencode(local.cloudwatch_agent_config)), 0, 8)}"

  parameters = {
    action                        = "configure"
    mode                          = "ec2"
    optionalConfigurationSource   = "ssm"
    optionalConfigurationLocation = aws_ssm_parameter.cloudwatch_agent_config[0].name
    optionalRestart               = "yes"
  }

  targets {
    key    = "tag:${var.ssm_target_tag_key}"
    values = [var.ssm_target_tag_value]
  }

  depends_on = [
    aws_cloudwatch_log_group.http_access,
    aws_cloudwatch_log_group.bootstrap,
    aws_ssm_association.install_cloudwatch_agent
  ]
}

resource "aws_sns_topic" "monitoring" {
  count = var.enable_monitoring ? 1 : 0

  name         = local.sns_topic_name
  display_name = "${var.project_name} Monitoring Alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count = var.enable_monitoring && local.has_notification_email ? 1 : 0

  topic_arn = aws_sns_topic.monitoring[0].arn
  protocol  = "email"
  endpoint  = trimspace(var.notification_email)
}

data "aws_iam_policy_document" "sns_topic" {
  count = var.enable_monitoring ? 1 : 0

  statement {
    sid    = "DefaultOwnerAccess"
    effect = "Allow"
    actions = [
      "SNS:AddPermission",
      "SNS:DeleteTopic",
      "SNS:GetTopicAttributes",
      "SNS:ListSubscriptionsByTopic",
      "SNS:Publish",
      "SNS:RemovePermission",
      "SNS:SetTopicAttributes",
      "SNS:Subscribe"
    ]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    resources = [aws_sns_topic.monitoring[0].arn]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceOwner"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }

  statement {
    sid     = "AllowEventBridgePublish"
    effect  = "Allow"
    actions = ["SNS:Publish"]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }

    resources = [aws_sns_topic.monitoring[0].arn]
  }

  statement {
    sid     = "AllowCloudWatchAlarmsPublish"
    effect  = "Allow"
    actions = ["SNS:Publish"]

    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }

    resources = [aws_sns_topic.monitoring[0].arn]
  }
}

resource "aws_sns_topic_policy" "monitoring" {
  count = var.enable_monitoring ? 1 : 0

  arn    = aws_sns_topic.monitoring[0].arn
  policy = data.aws_iam_policy_document.sns_topic[0].json
}

resource "aws_cloudwatch_log_metric_filter" "http_404" {
  count = var.enable_monitoring ? 1 : 0

  name           = local.metric_filter_name
  log_group_name = aws_cloudwatch_log_group.http_access[0].name
  pattern        = "{ $.log = \"* 404 *\" }"

  metric_transformation {
    name      = local.metric_filter_name
    namespace = local.metric_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "http_404" {
  count = var.enable_monitoring ? 1 : 0

  alarm_name          = local.metric_filter_name
  alarm_description   = "Alert when too many 404s detected on an instance"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = local.metric_filter_name
  namespace           = local.metric_namespace
  period              = 60
  statistic           = "Sum"
  threshold           = 5
  treat_missing_data  = "missing"
  alarm_actions       = [aws_sns_topic.monitoring[0].arn]
}

resource "aws_cloudwatch_metric_alarm" "ec2_cpu_high" {
  count = var.enable_monitoring && trimspace(var.autoscaling_group_name) != "" ? 1 : 0

  alarm_name          = local.ec2_cpu_alarm_name
  alarm_description   = "Alert when average EC2 CPU in the Auto Scaling Group is greater than or equal to ${var.ec2_cpu_alarm_threshold}%"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = var.ec2_cpu_alarm_threshold
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.ec2_cpu_alarm_actions

  dimensions = {
    AutoScalingGroupName = var.autoscaling_group_name
  }
}

resource "aws_cloudwatch_metric_alarm" "ec2_memory_high" {
  count = var.enable_monitoring && trimspace(var.autoscaling_group_name) != "" ? 1 : 0

  alarm_name          = local.ec2_memory_alarm_name
  alarm_description   = "Alert when average EC2 memory in the Auto Scaling Group is greater than or equal to ${var.ec2_memory_alarm_threshold}%"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "mem_used_percent"
  namespace           = "CWAgent"
  period              = 60
  statistic           = "Average"
  threshold           = var.ec2_memory_alarm_threshold
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.monitoring[0].arn]

  dimensions = {
    AutoScalingGroupName = var.autoscaling_group_name
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_cpu_high" {
  count = var.enable_monitoring && trimspace(local.rds_db_identifier) != "" ? 1 : 0

  alarm_name          = local.rds_cpu_alarm_name
  alarm_description   = "Alert when RDS CPU is greater than or equal to ${var.rds_cpu_alarm_threshold}%"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Average"
  threshold           = var.rds_cpu_alarm_threshold
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.monitoring[0].arn]

  dimensions = {
    DBInstanceIdentifier = local.rds_db_identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_free_storage_low" {
  count = var.enable_monitoring && trimspace(local.rds_db_identifier) != "" ? 1 : 0

  alarm_name          = local.rds_storage_alarm_name
  alarm_description   = "Alert when RDS free storage is less than or equal to ${var.rds_free_storage_threshold_bytes} bytes"
  comparison_operator = "LessThanOrEqualToThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Average"
  threshold           = var.rds_free_storage_threshold_bytes
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.monitoring[0].arn]

  dimensions = {
    DBInstanceIdentifier = local.rds_db_identifier
  }
}

resource "aws_cloudwatch_event_rule" "ec2_stopped_terminated" {
  count = var.enable_monitoring ? 1 : 0

  name        = local.event_rule_name
  description = "Notify when EC2 instances stop or terminate."

  event_pattern = jsonencode({
    source        = ["aws.ec2"]
    "detail-type" = ["EC2 Instance State-change Notification"]
    detail = {
      state = ["stopped", "terminated"]
    }
  })
}

resource "aws_cloudwatch_event_target" "ec2_state_to_sns" {
  count = var.enable_monitoring ? 1 : 0

  rule = aws_cloudwatch_event_rule.ec2_stopped_terminated[0].name
  arn  = aws_sns_topic.monitoring[0].arn

  depends_on = [aws_sns_topic_policy.monitoring]
}

resource "aws_cloudwatch_event_rule" "rds_problem" {
  count = var.enable_monitoring && trimspace(local.rds_db_identifier) != "" ? 1 : 0

  name        = local.rds_event_rule_name
  description = "Notify when the project RDS DB reports availability, failure, failover, or low storage events."

  event_pattern = jsonencode({
    source        = ["aws.rds"]
    "detail-type" = ["RDS DB Instance Event"]
    detail = {
      SourceIdentifier = [local.rds_db_identifier]
      SourceType       = ["DB_INSTANCE"]
      EventCategories  = var.rds_event_categories
    }
  })
}

resource "aws_cloudwatch_event_target" "rds_problem_to_sns" {
  count = var.enable_monitoring && trimspace(local.rds_db_identifier) != "" ? 1 : 0

  rule = aws_cloudwatch_event_rule.rds_problem[0].name
  arn  = aws_sns_topic.monitoring[0].arn

  depends_on = [aws_sns_topic_policy.monitoring]
}
