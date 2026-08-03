locals {
  resource_prefix = "${var.name}-${lower(var.environment)}"

  tags = merge(
    var.common_tags,
    {
      Environment = lower(var.environment)
      ManagedBy   = "Terraform"
      Module      = "security"
    }
  )
}

# ---------------------------------------------------------
# ALB security group
# ---------------------------------------------------------

resource "aws_security_group" "alb" {
  name_prefix = "${local.resource_prefix}-alb-"
  description = "Controls traffic reaching the application load balancer."
  vpc_id      = var.vpc_id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-alb-sg"
      Tier = "load-balancer"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = var.enable_http ? var.alb_ingress_cidr_blocks : toset([])

  security_group_id = aws_security_group.alb.id

  description = "Allow HTTP traffic to the application load balancer."

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
  cidr_ipv4   = each.value
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = var.enable_https ? var.alb_ingress_cidr_blocks : toset([])

  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS traffic to the application load balancer."

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
  cidr_ipv4   = each.value
}

# ---------------------------------------------------------
# EC2 application security group
# ---------------------------------------------------------

resource "aws_security_group" "application" {
  name_prefix = "${local.resource_prefix}-app-"
  description = "Controls traffic reaching application EC2 instances."
  vpc_id      = var.vpc_id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-app-sg"
      Tier = "application"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}



resource "aws_vpc_security_group_ingress_rule" "application_from_alb" {
  security_group_id = aws_security_group.application.id

  description = "Allow application traffic only from the ALB."

  referenced_security_group_id = aws_security_group.alb.id

  ip_protocol = "tcp"
  from_port   = var.application_port
  to_port     = var.application_port
}

resource "aws_vpc_security_group_ingress_rule" "application_ssh" {
  for_each = var.enable_ssh ? var.ssh_ingress_cidr_blocks : toset([])

  security_group_id = aws_security_group.application.id

  description = "Allow restricted SSH administration."

  ip_protocol = "tcp"
  from_port   = 22
  to_port     = 22
  cidr_ipv4   = each.value
}

# ---------------------------------------------------------
# RDS security group
# ---------------------------------------------------------

resource "aws_security_group" "database" {
  name_prefix = "${local.resource_prefix}-db-"
  description = "Controls traffic reaching the RDS database."
  vpc_id      = var.vpc_id

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-db-sg"
      Tier = "database"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_application" {
  security_group_id = aws_security_group.database.id

  description = "Allow database traffic only from application instances."

  referenced_security_group_id = aws_security_group.application.id

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
}

# ---------------------------------------------------------
# ALB outbound rules
# ---------------------------------------------------------

resource "aws_vpc_security_group_egress_rule" "alb_to_application" {
  security_group_id = aws_security_group.alb.id

  description = "Allow ALB traffic to application instances."

  referenced_security_group_id = aws_security_group.application.id

  ip_protocol = "tcp"
  from_port   = var.application_port
  to_port     = var.application_port
}


# ---------------------------------------------------------
# Application outbound rules
# ---------------------------------------------------------

resource "aws_vpc_security_group_egress_rule" "application_to_database" {
  security_group_id = aws_security_group.application.id

  description = "Allow application instances to connect to the database."

  referenced_security_group_id = aws_security_group.database.id

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
}

resource "aws_vpc_security_group_egress_rule" "application_http" {
  security_group_id = aws_security_group.application.id

  description = "Allow HTTP access for operating system package repositories."

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
}

resource "aws_vpc_security_group_egress_rule" "application_https" {
  security_group_id = aws_security_group.application.id

  description = "Allow HTTPS access for package repositories and AWS APIs."

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}