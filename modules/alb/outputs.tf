output "load_balancer_id" {
  description = "ID of the Application Load Balancer."
  value       = aws_lb.this.id
}

output "load_balancer_arn" {
  description = "ARN of the Application Load Balancer."
  value       = aws_lb.this.arn
}

output "load_balancer_name" {
  description = "Name of the Application Load Balancer."
  value       = aws_lb.this.name
}

output "load_balancer_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = aws_lb.this.dns_name
}

output "load_balancer_zone_id" {
  description = "Route 53 hosted zone ID of the Application Load Balancer."
  value       = aws_lb.this.zone_id
}

output "target_group_arn" {
  description = "ARN of the application target group."
  value       = aws_lb_target_group.application.arn
}

output "target_group_name" {
  description = "Name of the application target group."
  value       = aws_lb_target_group.application.name
}

output "http_listener_arn" {
  description = "ARN of the HTTP listener, when enabled."
  value       = try(aws_lb_listener.http[0].arn, null)
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener, when enabled."
  value       = try(aws_lb_listener.https[0].arn, null)
}

output "application_url" {
  description = "Default URL used to access the ALB."

  value = var.enable_https ? (
    "https://${aws_lb.this.dns_name}"
  ) : (
    "http://${aws_lb.this.dns_name}"
  )
}