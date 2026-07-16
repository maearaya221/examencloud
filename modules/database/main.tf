resource "aws_db_subnet_group" "main" {
  count      = var.create_db ? 1 : 0
  name       = lower("${var.project_name}-db-subnet-group")
  subnet_ids = var.subnet_ids

  tags = {
    Name      = "${var.project_name}-db-subnet-group"
    Project   = var.project_name
    project   = var.project_name
    Backup    = "daily"
    ManagedBy = "Terraform"
  }
}

resource "aws_db_instance" "mysql" {
  count             = var.create_db ? 1 : 0
  allocated_storage = var.db_config.storage
  storage_type      = try(var.db_config.storage_type, "gp3")
  storage_encrypted = try(var.db_config.storage_encrypted, true)
  engine            = var.db_config.engine
  engine_version    = var.db_config.engine_version
  instance_class    = var.db_config.instance_class

  identifier = lower("${var.project_name}-db")
  db_name    = var.db_config.db_name
  multi_az   = try(var.db_config.multi_az, true)

  username                = var.db_config.username
  password                = var.db_config.password
  backup_retention_period = try(var.db_config.backup_retention_period, 7)
  backup_window           = try(var.db_config.backup_window, "04:00-05:00")
  skip_final_snapshot     = true
  publicly_accessible     = false
  vpc_security_group_ids  = [var.security_group_id]
  db_subnet_group_name    = aws_db_subnet_group.main[0].name

  tags = {
    Name      = lower("${var.project_name}-db")
    Project   = var.project_name
    project   = var.project_name
    Backup    = "daily"
    ManagedBy = "Terraform"
  }
}
