locals {
  environment = lower(var.environment)

  resource_prefix = substr(
    "${var.name}-${local.environment}",
    0,
    24
  )

  alb_name = substr(
    "${local.resource_prefix}-alb",
    0,
    32
  )

  target_group_name = substr(
    "${local.resource_prefix}-app-tg",
    0,
    32
  )

  tags = merge(
    var.common_tags,
    {
      Environment = local.environment
      ManagedBy   = "Terraform"
      Module      = "alb"
    }
  )
}

# ---------------------------------------------------------
# Application Load Balancer
# ---------------------------------------------------------

resource "aws_lb" "this" {
  name = local.alb_name

  internal           = var.internal
  load_balancer_type = "application"
  ip_address_type    = var.ip_address_type

  security_groups = tolist(var.security_group_ids)
  subnets         = tolist(var.public_subnet_ids)

  enable_deletion_protection       = var.enable_deletion_protection
  drop_invalid_header_fields       = var.drop_invalid_header_fields
  enable_http2                     = var.enable_http2
  idle_timeout                     = var.idle_timeout
  enable_cross_zone_load_balancing = true

  tags = merge(
    local.tags,
    {
      Name = local.alb_name
      Tier = "load-balancer"
    }
  )

  lifecycle {
    precondition {
      condition = (
        var.enable_http ||
        var.enable_https
      )

      error_message = "At least one ALB listener must be enabled."
    }

    precondition {
      condition = (
        !var.enable_https ||
        (
          var.certificate_arn != null &&
          startswith(var.certificate_arn, "arn:aws:acm:")
        )
      )

      error_message = "certificate_arn must be provided when HTTPS is enabled."
    }

    precondition {
      condition = (
        !var.http_redirect_to_https ||
        var.enable_https
      )

      error_message = "http_redirect_to_https requires enable_https to be true."
    }
  }
}

# ---------------------------------------------------------
# Application target group
# ---------------------------------------------------------

resource "aws_lb_target_group" "application" {
  name = local.target_group_name

  vpc_id     = var.vpc_id
  port       = var.application_port
  protocol   = upper(var.target_protocol)
  target_type = var.target_type

  deregistration_delay = var.deregistration_delay

  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled = var.health_check_enabled

    protocol = upper(var.health_check_protocol)
    port     = var.health_check_port
    path     = var.health_check_path
    matcher  = var.health_check_matcher

    interval = var.health_check_interval
    timeout  = var.health_check_timeout

    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
  }

  tags = merge(
    local.tags,
    {
      Name = local.target_group_name
      Tier = "application"
    }
  )

  lifecycle {
    create_before_destroy = true

    precondition {
      condition = (
        var.health_check_timeout <
        var.health_check_interval
      )

      error_message = "health_check_timeout must be less than health_check_interval."
    }
  }
}

# ---------------------------------------------------------
# HTTP listener
#
# When HTTPS is enabled and redirect is requested:
# HTTP 80 -> HTTPS 443
#
# Otherwise:
# HTTP 80 -> Application target group
# ---------------------------------------------------------

resource "aws_lb_listener" "http" {
  count = var.enable_http ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port     = 80
  protocol = "HTTP"

  dynamic "default_action" {
    for_each = (
      var.enable_https &&
      var.http_redirect_to_https
    ) ? [1] : []

    content {
      type = "redirect"

      redirect {
        protocol    = "HTTPS"
        port        = "443"
        status_code = "HTTP_301"
      }
    }
  }

  dynamic "default_action" {
    for_each = (
      var.enable_https &&
      var.http_redirect_to_https
    ) ? [] : [1]

    content {
      type             = "forward"
      target_group_arn = aws_lb_target_group.application.arn
    }
  }

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-http-listener"
    }
  )
}

# ---------------------------------------------------------
# HTTPS listener
# ---------------------------------------------------------

resource "aws_lb_listener" "https" {
  count = var.enable_https ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port            = 443
  protocol        = "HTTPS"
  ssl_policy      = var.ssl_policy
  certificate_arn = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.application.arn
  }

  tags = merge(
    local.tags,
    {
      Name = "${local.resource_prefix}-https-listener"
    }
  )
}