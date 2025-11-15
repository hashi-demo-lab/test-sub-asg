# ============================================================================
# User Story 3: Monitor Infrastructure Health and Performance (CloudWatch Dashboard)
# ============================================================================

# CloudWatch Dashboard for Infrastructure Monitoring
# Purpose: Real-time visibility into instance health, scaling events, CPU utilization, and request patterns
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${local.name_prefix}-infrastructure"

  dashboard_body = jsonencode({
    widgets = [
      # Widget 1: Target Health (Healthy vs Unhealthy Instance Count)
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", {
              stat  = "Average"
              label = "Healthy Targets"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
                TargetGroup  = module.alb.target_groups["instances"].arn_suffix
              }
            }],
            [".", "UnHealthyHostCount", {
              stat  = "Average"
              label = "Unhealthy Targets"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
                TargetGroup  = module.alb.target_groups["instances"].arn_suffix
              }
            }]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "Target Health"
          yAxis = {
            left = {
              min = 0
            }
          }
        }
      },

      # Widget 2: Instance Count (Desired vs In-Service Instances)
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/AutoScaling", "GroupDesiredCapacity", {
              stat  = "Average"
              label = "Desired Capacity"
              dimensions = {
                AutoScalingGroupName = module.asg.autoscaling_group_name
              }
            }],
            [".", "GroupInServiceInstances", {
              stat  = "Average"
              label = "In Service"
              dimensions = {
                AutoScalingGroupName = module.asg.autoscaling_group_name
              }
            }],
            [".", "GroupTotalInstances", {
              stat  = "Average"
              label = "Total Instances"
              dimensions = {
                AutoScalingGroupName = module.asg.autoscaling_group_name
              }
            }]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "Instance Count"
          yAxis = {
            left = {
              min = 0
            }
          }
        }
      },

      # Widget 3: CPU Utilization (Average CPU Across All Instances - Triggers Scaling)
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", {
              stat  = "Average"
              label = "Average CPU"
              dimensions = {
                AutoScalingGroupName = module.asg.autoscaling_group_name
              }
            }]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "CPU Utilization (Scaling Trigger at ${var.cpu_target_value}%)"
          yAxis = {
            left = {
              min = 0
              max = 100
            }
          }
          annotations = {
            horizontal = [
              {
                label = "Scaling Threshold"
                value = var.cpu_target_value
              }
            ]
          }
        }
      },

      # Widget 4: Request Metrics (Request Count and Response Time)
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", {
              stat  = "Sum"
              label = "Request Count"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
              }
            }],
            [".", "TargetResponseTime", {
              stat  = "Average"
              label = "Response Time (s)"
              yAxis = "right"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
              }
            }]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "Request Metrics"
          yAxis = {
            left = {
              label = "Request Count"
            }
            right = {
              label = "Response Time (s)"
            }
          }
        }
      },

      # Widget 5: HTTP Status Codes (2xx, 4xx, 5xx Distribution)
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 24
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "HTTPCode_Target_2XX_Count", {
              stat  = "Sum"
              label = "2xx Success"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
              }
            }],
            [".", "HTTPCode_Target_4XX_Count", {
              stat  = "Sum"
              label = "4xx Client Error"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
              }
            }],
            [".", "HTTPCode_Target_5XX_Count", {
              stat  = "Sum"
              label = "5xx Server Error"
              dimensions = {
                LoadBalancer = module.alb.arn_suffix
              }
            }]
          ]
          period = 60
          stat   = "Sum"
          region = var.region
          title  = "HTTP Status Codes"
          yAxis = {
            left = {
              min = 0
            }
          }
        }
      }
    ]
  })
}
