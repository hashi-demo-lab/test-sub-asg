locals {
  # Environment identifier
  environment = "dev"

  # Naming prefix for all resources
  name_prefix = "${local.environment}-web"

  # Common tags applied to all resources
  common_tags = {
    Application = "auto-scaling-web-infrastructure"
    Environment = local.environment
    Project     = "auto-scaling-web-infrastructure"
    ManagedBy   = "Terraform"
    Feature     = "001-asg-alb-monitoring"
    Repository  = "test-sub-asg"
  }
}
