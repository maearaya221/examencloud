resource "aws_lb" "app" {
  count                      = var.enable_alb ? 1 : 0
  name                       = var.alb_config.name
  load_balancer_type         = "application"
  internal                   = var.alb_config.internal
  security_groups            = var.security_group_ids
  subnets                    = var.subnet_ids
  enable_deletion_protection = false
}

resource "aws_lb_target_group" "app" {
  count    = var.enable_alb ? 1 : 0
  name     = "${var.project_name}-tg"
  port     = var.alb_config.target_port
  protocol = var.alb_config.target_protocol
  vpc_id   = var.vpc_id

  health_check {
    path                = try(var.alb_config.health_check_path, "/")
    protocol            = var.alb_config.target_protocol
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_listener" "http" {
  count             = var.enable_alb ? 1 : 0
  load_balancer_arn = aws_lb.app[0].arn
  port              = var.alb_config.listener_port
  protocol          = var.alb_config.protocol

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app[0].arn
  }
}

resource "aws_lb_listener" "https" {
  count = var.enable_alb && trimspace(try(var.alb_config.certificate_arn, "")) != "" ? 1 : 0

  load_balancer_arn = aws_lb.app[0].arn
  port              = try(var.alb_config.https_listener_port, 443)
  protocol          = "HTTPS"
  ssl_policy        = try(var.alb_config.ssl_policy, "ELBSecurityPolicy-TLS13-1-2-2021-06")
  certificate_arn   = var.alb_config.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app[0].arn
  }
}
