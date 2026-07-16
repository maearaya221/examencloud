locals {
  public_subnets  = { for k, v in var.subnets_config : k => v if v.public }
  private_subnets = { for k, v in var.subnets_config : k => v if !v.public }

  app_private_subnets = {
    for k, v in local.private_subnets : k => v
    if try(v.tier, "app") == "app"
  }

  db_private_subnets = {
    for k, v in local.private_subnets : k => v
    if try(v.tier, "app") == "db"
  }

  public_subnet_keys_by_az = {
    for k, v in local.public_subnets : v.az => k
  }
}

resource "aws_vpc" "main" {
  count                = var.enable_network ? 1 : 0
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = var.project_name }
}

resource "aws_subnet" "public" {
  for_each                = var.enable_network ? local.public_subnets : {}
  vpc_id                  = aws_vpc.main[0].id
  cidr_block              = cidrsubnet(aws_vpc.main[0].cidr_block, 8, each.value.net_num)
  availability_zone       = each.value.az
  map_public_ip_on_launch = true
  tags = {
    Name = each.key
    Tier = "public"
  }
}

resource "aws_subnet" "private" {
  for_each                = var.enable_network ? local.private_subnets : {}
  vpc_id                  = aws_vpc.main[0].id
  cidr_block              = cidrsubnet(aws_vpc.main[0].cidr_block, 8, each.value.net_num)
  availability_zone       = each.value.az
  map_public_ip_on_launch = false
  tags = {
    Name = each.key
    Tier = try(each.value.tier, "app")
  }
}

resource "aws_internet_gateway" "main" {
  count  = var.enable_network ? 1 : 0
  vpc_id = aws_vpc.main[0].id
}

resource "aws_eip" "nat" {
  for_each = var.enable_network && var.enable_nat_gateway ? local.public_subnets : {}
  domain   = "vpc"

  tags = {
    Name = "${each.key}-nat-eip"
  }

  depends_on = [aws_internet_gateway.main]
}

resource "aws_nat_gateway" "public" {
  for_each      = var.enable_network && var.enable_nat_gateway ? local.public_subnets : {}
  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id

  tags = {
    Name = "${each.key}-nat"
  }

  depends_on = [aws_internet_gateway.main]
}

resource "aws_route_table" "public" {
  count  = var.enable_network ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main[0].id
  }
}

resource "aws_route_table" "app_private" {
  for_each = var.enable_network ? local.app_private_subnets : {}
  vpc_id   = aws_vpc.main[0].id

  dynamic "route" {
    for_each = var.enable_nat_gateway ? [1] : []

    content {
      cidr_block = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.public[
        lookup(local.public_subnet_keys_by_az, each.value.az, sort(keys(local.public_subnets))[0])
      ].id
    }
  }

  tags = {
    Name = "${each.key}-rt"
  }
}

resource "aws_route_table" "db_private" {
  count  = var.enable_network && length(local.db_private_subnets) > 0 ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  tags = {
    Name = "${var.project_name}-db-private-rt"
  }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public[0].id
}

resource "aws_route_table_association" "app_private" {
  for_each       = { for k, v in aws_subnet.private : k => v if contains(keys(local.app_private_subnets), k) }
  subnet_id      = each.value.id
  route_table_id = aws_route_table.app_private[each.key].id
}

resource "aws_route_table_association" "db_private" {
  for_each       = { for k, v in aws_subnet.private : k => v if contains(keys(local.db_private_subnets), k) }
  subnet_id      = each.value.id
  route_table_id = aws_route_table.db_private[0].id
}
