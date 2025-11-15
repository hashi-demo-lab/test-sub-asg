# ============================================================================
# User Story 1: Deploy Elastic Application Instances (Auto-Scaling Group)
# ============================================================================

# Instance Security Group
# Purpose: Control network access to EC2 instances - only allow HTTP from ALB
module "instance_sg" {
  source  = "app.terraform.io/hashi-demos-apj/security-group/aws"
  version = "~> 5.3.0"

  name        = "${local.name_prefix}-instance-sg"
  description = "Security group for web instances - allow HTTP traffic from ALB only"
  vpc_id      = data.aws_vpc.default.id

  # Ingress: HTTP from ALB security group only (least privilege)
  ingress_with_source_security_group_id = [
    {
      from_port                = 80
      to_port                  = 80
      protocol                 = "tcp"
      description              = "HTTP from ALB only"
      source_security_group_id = module.alb.security_group_id
    }
  ]

  # Egress: Allow all outbound (for system updates, external APIs)
  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      description = "Allow all outbound traffic"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  tags = local.common_tags
}

# Auto Scaling Group with Launch Template
# Purpose: Dynamic instance fleet management with self-healing and CPU-based scaling
module "asg" {
  source  = "app.terraform.io/hashi-demos-apj/autoscaling/aws"
  version = "~> 9.0.0"

  name = "${local.name_prefix}-asg"

  # Capacity Configuration (2-4 instances for HA and cost control)
  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  # Network Configuration (multi-AZ for high availability)
  vpc_zone_identifier = data.aws_subnets.default.ids

  # Health Check Configuration (ELB-based health checks with 5-minute grace period)
  health_check_type         = "ELB"
  health_check_grace_period = 300
  wait_for_capacity_timeout = "10m"

  # ALB Integration (attach instances to ALB target group)
  traffic_source_attachments = {
    alb = {
      traffic_source_identifier = module.alb.target_groups["instances"].arn
      traffic_source_type       = "elbv2"
    }
  }

  # Launch Template Configuration
  create_launch_template      = true
  launch_template_name        = "${local.name_prefix}-lt"
  launch_template_description = "Launch template for auto-scaling web instances"

  # Instance Configuration (Amazon Linux 2023, t3.micro)
  image_id          = data.aws_ami.amazon_linux_2023.id
  instance_type     = var.instance_type
  enable_monitoring = true  # Enable detailed CloudWatch metrics
  ebs_optimized     = false # Not needed for t3.micro

  # User data for instance initialization (optional)
  user_data = var.user_data != "" ? base64encode(var.user_data) : base64encode(<<-EOF
    #!/bin/bash
    # Basic web server setup for health check endpoint
    yum update -y
    yum install -y nginx
    systemctl start nginx
    systemctl enable nginx

    # Create health check endpoint
    echo "healthy" > /usr/share/nginx/html/health

    # Configure nginx to serve health endpoint
    cat > /etc/nginx/conf.d/health.conf <<'NGINX'
    server {
        listen 80;
        location /health {
            access_log off;
            return 200 "healthy\n";
            add_header Content-Type text/plain;
        }
    }
    NGINX

    systemctl reload nginx
  EOF
  )

  # Security Groups
  security_groups = [module.instance_sg.security_group_id]

  # Block Device Mapping (30GB gp3 encrypted root volume - minimum required by AMI snapshot)
  block_device_mappings = [
    {
      device_name = "/dev/xvda"
      ebs = {
        volume_size           = 30
        volume_type           = "gp3"
        delete_on_termination = true
        encrypted             = true
      }
    }
  ]

  # IMDSv2 Configuration (Security Best Practice - Enforce IMDSv2)
  metadata_options = {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # Enforce IMDSv2
    http_put_response_hop_limit = 1
  }

  # IAM Configuration (Optional - for AWS Systems Manager access)
  create_iam_instance_profile = var.iam_instance_profile == "" ? true : false
  iam_role_name               = var.iam_instance_profile == "" ? "${local.name_prefix}-instance-role" : null
  iam_role_policies = var.iam_instance_profile == "" ? {
    SSM = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  } : {}

  # Target Tracking Scaling Policy (CPU-based auto-scaling)
  # Scale-out: CPU > 70% for 2 minutes
  # Scale-in: CPU < 70% for 5 minutes (default cooldown)
  scaling_policies = {
    target_tracking_cpu = {
      policy_type = "TargetTrackingScaling"
      target_tracking_configuration = {
        predefined_metric_specification = {
          predefined_metric_type = "ASGAverageCPUUtilization"
        }
        target_value = var.cpu_target_value
      }
    }
  }

  # CloudWatch Metrics (for monitoring and dashboards)
  enabled_metrics = [
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupMaxSize",
    "GroupMinSize",
    "GroupTotalInstances"
  ]

  # Termination Policies (terminate oldest instances first)
  termination_policies = ["OldestInstance"]

  tags = local.common_tags
}

# ============================================================================
# User Story 2: Distribute Traffic Across Instances (Application Load Balancer)
# ============================================================================

# Application Load Balancer with Integrated Security Group
# Purpose: Single entry point for HTTP traffic with automatic distribution across healthy instances
module "alb" {
  source  = "app.terraform.io/hashi-demos-apj/alb/aws"
  version = "~> 10.1.0"

  name               = "${local.name_prefix}-alb"
  vpc_id             = data.aws_vpc.default.id
  subnets            = data.aws_subnets.default.ids
  load_balancer_type = "application"
  internal           = false # Public-facing ALB

  # Integrated ALB Security Group
  create_security_group = true
  security_group_name   = "${local.name_prefix}-alb-sg"

  # Ingress: HTTP and HTTPS from internet
  security_group_ingress_rules = {
    http = {
      from_port   = 80
      to_port     = 80
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
      description = "Allow HTTP from internet"
    }
    https = {
      from_port   = 443
      to_port     = 443
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
      description = "Allow HTTPS from internet (future use)"
    }
  }

  # Egress: HTTP to instance security group only
  security_group_egress_rules = {
    to_instances = {
      from_port                    = 80
      to_port                      = 80
      ip_protocol                  = "tcp"
      referenced_security_group_id = module.instance_sg.security_group_id
      description                  = "Forward HTTP traffic to instances"
    }
  }

  # HTTP Listener (port 80, forward to target group)
  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"
      forward = {
        target_group_key = "instances"
      }
    }
  }

  # Target Group Configuration with Health Checks
  # Health checks: /health endpoint, 30s interval, 3 healthy threshold, 2 unhealthy threshold, 5s timeout
  target_groups = {
    instances = {
      name_prefix          = "web-"
      protocol             = "HTTP"
      port                 = 80
      target_type          = "instance"
      vpc_id               = data.aws_vpc.default.id
      deregistration_delay = 300   # 5 minutes drain time
      create_attachment    = false # ASG manages target registration

      health_check = {
        enabled             = true
        healthy_threshold   = 3
        interval            = 30
        matcher             = "200"
        path                = var.health_check_path
        port                = "traffic-port"
        protocol            = "HTTP"
        timeout             = 5
        unhealthy_threshold = 2
      }
    }
  }

  tags = local.common_tags
}
