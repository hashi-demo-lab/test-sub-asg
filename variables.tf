variable "region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "ap-southeast-2"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.region))
    error_message = "Region must be a valid AWS region format (e.g., ap-southeast-2)."
  }
}

variable "instance_type" {
  description = "EC2 instance type for auto-scaling group instances"
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^t3\\.(nano|micro|small|medium|large|xlarge|2xlarge)$", var.instance_type))
    error_message = "Instance type must be a valid t3 instance type (e.g., t3.micro)."
  }
}

variable "min_size" {
  description = "Minimum number of instances in auto-scaling group (for high availability)"
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2 && var.min_size <= 4
    error_message = "Minimum size must be between 2 and 4 instances for HA requirements."
  }
}

variable "max_size" {
  description = "Maximum number of instances in auto-scaling group (for cost control)"
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= 2 && var.max_size <= 4
    error_message = "Maximum size must be between 2 and 4 instances for cost constraints."
  }
}

variable "desired_capacity" {
  description = "Desired number of instances in auto-scaling group"
  type        = number
  default     = 2

  validation {
    condition     = var.desired_capacity >= 2 && var.desired_capacity <= 4
    error_message = "Desired capacity must be between min_size and max_size (2-4 instances)."
  }
}

variable "cpu_target_value" {
  description = "Target average CPU utilization percentage for auto-scaling (triggers scale-out at this threshold)"
  type        = number
  default     = 70.0

  validation {
    condition     = var.cpu_target_value > 0 && var.cpu_target_value <= 100
    error_message = "CPU target value must be between 0 and 100 percent."
  }
}

variable "health_check_path" {
  description = "HTTP path for ALB health check endpoint (application must respond with HTTP 200 at this path)"
  type        = string
  default     = "/health"

  validation {
    condition     = can(regex("^/", var.health_check_path))
    error_message = "Health check path must start with / (e.g., /health)."
  }
}

variable "user_data" {
  description = "User data script to run on instance launch (base64 encoded or plain text)"
  type        = string
  default     = ""
}

variable "iam_instance_profile" {
  description = "IAM instance profile ARN for EC2 instances (optional, for AWS service access)"
  type        = string
  default     = ""
}
