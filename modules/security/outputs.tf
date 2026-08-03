output "alb_security_group_id" {
  description = "ID of the Application Load Balancer security group."
  value       = aws_security_group.alb.id
}

output "application_security_group_id" {
  description = "ID of the application EC2 security group."
  value       = aws_security_group.application.id
}

output "database_security_group_id" {
  description = "ID of the RDS database security group."
  value       = aws_security_group.database.id
}

output "security_group_ids" {
  description = "Map containing all security group IDs."

  value = {
    alb         = aws_security_group.alb.id
    application = aws_security_group.application.id
    database    = aws_security_group.database.id
  }
}