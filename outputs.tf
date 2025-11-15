# ============================================================================
# User Story 2: ALB Outputs
# ============================================================================

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer (access point for the application)"
  value       = module.alb.dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = module.alb.arn
}

output "alb_zone_id" {
  description = "Canonical hosted zone ID of the load balancer (for Route53 alias records)"
  value       = module.alb.zone_id
}

output "target_group_arn" {
  description = "ARN of the ALB target group (instances are registered here)"
  value       = module.alb.target_groups["instances"].arn
}

output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = module.alb.security_group_id
}

# ============================================================================
# User Story 1: ASG Outputs
# ============================================================================

output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_arn
}

output "asg_min_size" {
  description = "Minimum size of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_min_size
}

output "asg_max_size" {
  description = "Maximum size of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_max_size
}

output "asg_desired_capacity" {
  description = "Desired capacity of the Auto Scaling Group"
  value       = module.asg.autoscaling_group_desired_capacity
}

output "launch_template_id" {
  description = "ID of the launch template used by the ASG"
  value       = module.asg.launch_template_id
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template"
  value       = module.asg.launch_template_latest_version
}

output "scaling_policy_arns" {
  description = "ARNs of auto-scaling policies"
  value       = module.asg.autoscaling_policy_arns
}

output "instance_security_group_id" {
  description = "ID of the instance security group"
  value       = module.instance_sg.security_group_id
}

# ============================================================================
# User Story 3: CloudWatch Outputs
# ============================================================================

output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "dashboard_arn" {
  description = "ARN of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_arn
}

# ============================================================================
# Quick Access Outputs
# ============================================================================

output "application_url" {
  description = "URL to access the application via the Application Load Balancer"
  value       = "http://${module.alb.dns_name}"
}

output "health_check_url" {
  description = "URL to test the health check endpoint"
  value       = "http://${module.alb.dns_name}${var.health_check_path}"
}

output "cloudwatch_dashboard_url" {
  description = "URL to access the CloudWatch dashboard in AWS Console"
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=${var.region}#dashboards:name=${aws_cloudwatch_dashboard.main.dashboard_name}"
}
