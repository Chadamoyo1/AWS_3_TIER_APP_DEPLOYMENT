###################################### 1. VPC ,Subnets,NAT GATEWAY, IGW, Route Tables ####################################################

#VPC Resource definition
resource "aws_vpc" "main_vpc" {
      cidr_block = "10.0.0.0/16"
      tags = {
        Name = "AppVulScan_vpc"
      }
    }

#Subnet Creation
# Pubic Subnets for the Web Tier
resource "aws_subnet" "public_subnet_1" {
      vpc_id            = aws_vpc.main_vpc.id
      cidr_block        = "10.0.1.0/24"
      availability_zone = "ap-south-1a"
      map_public_ip_on_launch = true # For public subnets
      tags = {
        Name = "PublicSubnetNginx1"
      }
    }

resource "aws_subnet" "public_subnet_2" {
      vpc_id            = aws_vpc.main_vpc.id
      cidr_block        = "10.0.2.0/24"
      availability_zone = "ap-south-1b"
      map_public_ip_on_launch = true # For public subnets
      tags = {
        Name = "PublicSubnetNginx2"
      }
    }

# Private Subnets for the Application Tier

resource "aws_subnet" "private_subnet_1" {
      vpc_id            = aws_vpc.main_vpc.id
      cidr_block        = "10.0.11.0/24"
      availability_zone = "ap-south-1a"
      map_public_ip_on_launch = false
      tags = {
        Name = "PrivateSubnetFlask1"
      }
    }

resource "aws_subnet" "private_subnet_2" {
      vpc_id            = aws_vpc.main_vpc.id
      cidr_block        = "10.0.12.0/24"
      availability_zone = "ap-south-1b"
      map_public_ip_on_launch = false
      tags = {
        Name = "PrivateSubnetFlask2"
      }
    }


# Private Subnets for the Database Tier


resource "aws_subnet" "private_subnet_3" {
      vpc_id            = aws_vpc.main_vpc.id
      cidr_block        = "10.0.21.0/24"
      availability_zone = "ap-south-1a"
      map_public_ip_on_launch = false
      tags = {
        Name = "PrivateSubnetDB1"
      }
    }

resource "aws_subnet" "private_subnet_4" {
      vpc_id            = aws_vpc.main_vpc.id
      cidr_block        = "10.0.22.0/24"
      availability_zone = "ap-south-1b"
      map_public_ip_on_launch = false
      tags = {
        Name = "PrivateSubnetDB2"
      }
    }

#Internet gateway and attach to VPC to enable internet connectivitry for public subnets

    resource "aws_internet_gateway" "main_igw" {
      vpc_id = aws_vpc.main_vpc.id
      tags = {
        Name = "AppVulScan_InternetGateway"
      }
    }

#NAT Gateway (For private subnets' outbound internet access)

    resource "aws_eip" "nat_gateway_eip" {
      domain = "vpc"
    }

    resource "aws_nat_gateway" "main_nat_gateway" {
      allocation_id = aws_eip.nat_gateway_eip.id
      subnet_id     = aws_subnet.public_subnet_1.id
      tags = {
        Name = "AppVulScan_NATGateway"
      }
    }

#Route tables

# Route Table for Web Tier instances

resource "aws_route_table" "public_rt_1" {
      vpc_id = aws_vpc.main_vpc.id
      route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.main_igw.id
      }
      tags = {
        Name = "PublicNginxRouteTable"
      }
    }

# Route Table for Application Tier instances

resource "aws_route_table" "private_rt_1" {
       vpc_id = aws_vpc.main_vpc.id 
       route {
        cidr_block = "0.0.0.0/0"
        nat_gateway_id = aws_nat_gateway.main_nat_gateway.id
      }
       tags = {
         Name = "FlaskRouteTable"
       }
     }

resource "aws_route_table" "private_rt_2" {
       vpc_id = aws_vpc.main_vpc.id
       route {
        cidr_block = "0.0.0.0/0"
        nat_gateway_id = aws_nat_gateway.main_nat_gateway.id
      }
       tags = {
         Name = "RDS RouteTable"
       }
     }
resource "aws_route_table_association" "public_subnet_association_1a" {
      subnet_id      = aws_subnet.public_subnet_1.id
      route_table_id = aws_route_table.public_rt_1.id
    }

resource "aws_route_table_association" "public_subnet_association_1b" {
      subnet_id      = aws_subnet.public_subnet_2.id
      route_table_id = aws_route_table.public_rt_1.id
    }

resource "aws_route_table_association" "private_subnet_association_1a" {
      subnet_id      = aws_subnet.private_subnet_1.id
      route_table_id = aws_route_table.private_rt_1.id
    }

resource "aws_route_table_association" "private_subnet_association_1b" {
      subnet_id      = aws_subnet.private_subnet_2.id
      route_table_id = aws_route_table.private_rt_1.id
    }

resource "aws_route_table_association" "private_subnet_association_2a" {
      subnet_id      = aws_subnet.private_subnet_3.id
      route_table_id = aws_route_table.private_rt_2.id
    }

resource "aws_route_table_association" "private_subnet_association_2b" {
      subnet_id      = aws_subnet.private_subnet_4.id
      route_table_id = aws_route_table.private_rt_2.id
    }

###################################### 2. EC2 Module (EC2 Instances, Autoscaling Group) ####################################################

#Creating Public Web Tier EC2 Instances 

resource "aws_instance" "nginx_instance_1" {
      ami           = "ami-0b982602dbb32c5bd"
      instance_type = "t2.micro"
      subnet_id     = aws_subnet.public_subnet_1.id
      vpc_security_group_ids = [aws_security_group.Nginx_sg.id]
      key_name      = "my-key" # Replace with your existing key pair name
      associate_public_ip_address = true
     # user_data = file("${path.module}/nginx.sh")

      tags = {
        Name = "Nginx_Instance1"
      }
    }

    
    resource "aws_instance" "nginx_instance_2" {
      ami           = "ami-0b982602dbb32c5bd"
      instance_type = "t2.micro"
      subnet_id     = aws_subnet.public_subnet_2.id
      vpc_security_group_ids = [aws_security_group.Nginx_sg.id]
      key_name      = "my-key"
      associate_public_ip_address = true
      # user_data = file("${path.module}/nginx.sh")
      tags = {
        Name = "Nginx_Instance_2"
      }
    }



# Provisoning Auto Scaling Group

# Creating launch template

resource "aws_launch_template" "flaskapp_template" {
  name_prefix   = "flask-app"
  image_id      = "ami-0b982602dbb32c5bd"
  instance_type = "t3.medium"
  key_name      = "my-key"

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.Flask_sg.id]
  }

  # user_data = base64encode(file("${path.module}/setup.sh"))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "Flask-ASG-Instance"
    }
  }
}

# Creating ASG

resource "aws_autoscaling_group" "flaskapp_asg" {
  desired_capacity   = 2
  max_size           = 3
  min_size           = 2


vpc_zone_identifier        = [
    aws_subnet.private_subnet_1.id,
    aws_subnet.private_subnet_2.id
  ]

    launch_template {
    id      = aws_launch_template.flaskapp_template.id
    version = "$Latest"
  }

  target_group_arns = [aws_lb_target_group.internal_target_group.arn]

  health_check_type         = "ELB"
  health_check_grace_period = 300

  tag {
    key                 = "Name"
    value               = "AppServer"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}


resource "aws_autoscaling_policy" "cpu_scale_out" {
  name                   = "cpu-scale-out"
  autoscaling_group_name = aws_autoscaling_group.flaskapp_asg.name
  policy_type            = "TargetTrackingScaling"
  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 90.0
  }
}
###################################### 3.ALB Module (Application Load Balancer with HTTPs)##################################################

#Generating a self signed certificate for ALB HTTPS configurations

# Generate a private key
resource "tls_private_key" "private_key" {
      algorithm = "RSA"
      rsa_bits  = 2048
    }

# Generate a self-signed certificate
    resource "tls_self_signed_cert" "self_signed_cert" {
      private_key_pem = tls_private_key.private_key.private_key_pem

      subject {
        common_name = "*.amazonaws.com" # Replace with your domain
        organization = "Zunde"
      }

      validity_period_hours = 8760 # 1 year
      is_ca_certificate     = false # Set to true for a root CA, or false for a server certificate
      allowed_uses = [
        "key_encipherment",
        "digital_signature",
        "server_auth",
      ]
    }

#Import the Certificate

    resource "aws_acm_certificate" "acm_cert" {
      private_key      = tls_private_key.private_key.private_key_pem
      certificate_body = tls_self_signed_cert.self_signed_cert.cert_pem
      # If you have a certificate chain, include it here
      # certificate_chain = "..." 

      tags = {
        Name = "self-signed-alb-cert"
      }
    }

resource "aws_lb" "appvulscan_external_alb" {
      name               = "external-load-balancer"
      internal           = false
      load_balancer_type = "application"
      subnets            = [aws_subnet.public_subnet_1.id, aws_subnet.public_subnet_2.id]
      security_groups    = [aws_security_group.ext_alb_sg.id]

      tags = {
        Name = "AppVulScanExternalALB"
      }
    }


#Target group for external ALB

   resource "aws_lb_target_group" "external_target_group" {
      name     = "External-Target-Group"
      port     = 8080
      protocol = "HTTP"
      vpc_id   = aws_vpc.main_vpc.id

      health_check {
        protocol = "HTTP"
        path     = "/health"
        port     = "8081"
        interval = 30
        timeout  = 5
        healthy_threshold   = 2
        unhealthy_threshold = 2
      }

      tags = {
      Name = "ExternalTargetGroup"
      }
   }


  #Register the two Nginx servers as targets for the External ALB within the specified target group.

 resource "aws_lb_target_group_attachment" "nginx_attachment_1" {
      target_group_arn = aws_lb_target_group.external_target_group.arn
      target_id        = aws_instance.nginx_instance_1.id
      port             = 80
    }

 resource "aws_lb_target_group_attachment" "nginx_attachment_2" {
      target_group_arn = aws_lb_target_group.external_target_group.arn
      target_id        = aws_instance.nginx_instance_2.id
      port             = 80
    }

  #Configuring Listeners

  #HTTP Listener

   resource "aws_lb_listener" "AppVulScan_http_listener" {
      load_balancer_arn = aws_lb.appvulscan_external_alb.arn
      port              = 80
      protocol          = "HTTP"

      default_action {
       type             = "redirect"
       redirect {
         port        = "443"
         protocol    = "HTTPS"
         status_code = "HTTP_301"
      }
    }
  }


#HTTPS Listener
resource "aws_lb_listener" "https_listener" {
  load_balancer_arn = aws_lb.appvulscan_external_alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08" # Or a more recent, desired SSL policy
  certificate_arn   = aws_acm_certificate.acm_cert.arn # ARN of your ACM certificate

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.external_target_group.arn
  }
}

#Configuring Internal Load Balancer

resource "aws_lb" "appvulscan_internal_alb" {
      name               = "int-load-balancer"
      internal           = true
      load_balancer_type = "application"
      subnets            = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id]
      security_groups    = [aws_security_group.int_alb_sg.id]

      tags = {
         Name = "AppVulScanInternalALB"
      }
    }

#Target Group for Internal ELB

resource "aws_lb_target_group" "internal_target_group" {
  name     = "Internal-Target-Group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main_vpc.id 

  health_check {
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "internal-app-target-group"
  }
}

resource "aws_lb_listener" "int_http_listener" {
  load_balancer_arn = aws_lb.appvulscan_internal_alb.arn
  port              = 80
  protocol          = "HTTP"
  

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.internal_target_group.arn
  }
}


###################################### 4. Security Module (IAM, Security Groups ,Secrets Manager and Generated passwords)  #################################################################################

# Security groups

# External ELB Security Group 

resource "aws_security_group" "ext_alb_sg" {
      name_prefix = "EXT_ALB_SG"
      vpc_id = aws_vpc.main_vpc.id

      ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"] 
      }

      ingress {
        from_port = 443
        to_port = 443
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"] 
      }


      egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
      }

      tags = {
        Name = "ExtAlbSecurityGroup"
      }
   }

# Web Tier EC2 Instances Security Group

resource "aws_security_group" "Nginx_sg" {
     name_prefix = "nginx_sg"
     vpc_id = aws_vpc.main_vpc.id

     ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        security_groups = [aws_security_group.ext_alb_sg.id]
      }



      ingress {
        from_port = 443
        to_port = 443
        protocol = "tcp"
        security_groups = [aws_security_group.ext_alb_sg.id]   
      }
 
      ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["10.0.0.0/16"] 
      }

      egress {
         from_port = 0
         to_port = 0
         protocol = "-1"
         cidr_blocks = ["0.0.0.0/0"]
     }

     tags = {
         Name = "NginxSecurityGroup"
     }
   }

# Internal ALB Security Group

resource "aws_security_group" "int_alb_sg" {
     name_prefix = "INT_ALB_SG"
     vpc_id = aws_vpc.main_vpc.id

     ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        security_groups = [aws_security_group.Nginx_sg.id] 
     }

     ingress {
        from_port = 443
        to_port = 443
        protocol = "tcp"
        security_groups = [aws_security_group.Nginx_sg.id]
     }
     
    ingress {
        from_port = 8000
        to_port = 8000
        protocol = "tcp"
        security_groups = [aws_security_group.Nginx_sg.id]
    }


    ingress {
    description     = "Allow SSH from EC2 Instance Connect Endpoint"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    cidr_blocks     = ["10.0.0.0/16"]
  }
     egress {
       from_port = 0
       to_port = 0
       protocol = "-1"
       cidr_blocks = ["0.0.0.0/0"]
     }

     tags = {
       Name = "IntAlbSecurityGroup"
     }
   }

# Application Tier EC2 instances security group

resource "aws_security_group" "Flask_sg" {
     name_prefix = "flask_sg"
     vpc_id = aws_vpc.main_vpc.id

     ingress {
       from_port = 80
       to_port = 80
       protocol = "tcp"
       security_groups = [aws_security_group.int_alb_sg.id]
    }
     
     ingress {
       from_port = 22
       to_port = 22
       protocol = "tcp"
       cidr_blocks = ["10.0.0.0/16"]
     
    }

    ingress {
        from_port = 8000
        to_port = 8000
        protocol = "tcp"
        security_groups = [aws_security_group.int_alb_sg.id]
    }
     egress {
       from_port = 0
       to_port = 0
       protocol = "-1"
       cidr_blocks = ["0.0.0.0/0"]
    }
     

    tags = {
      Name = "FlaskSecurityGroup"
    }
  }

# Database Tier Security Group

resource "aws_security_group" "DB_sg" {
     name_prefix = "db_sg"
     vpc_id = aws_vpc.main_vpc.id

     ingress {
       from_port = 3306
       to_port = 3306
       protocol = "tcp"
       security_groups = [aws_security_group.Flask_sg.id] 
       
     }
     egress {
       from_port = 0
       to_port = 0
       protocol = "-1"
       cidr_blocks = ["0.0.0.0/0"]
     }

     tags = {
       Name = "DBSecurityGroup"
     }
   }

# Secrets Manager

# DB Admin Credentials

resource "aws_secretsmanager_secret" "db_secret" {
  name        = "mariadb-secretv1"
  recovery_window_in_days = 0
  description = "Master credentials for RDS MariaDB"
}

resource "aws_secretsmanager_secret_version" "db_secret_version" {
  secret_id     = aws_secretsmanager_secret.db_secret.id
  secret_string = jsonencode({
    username = "mariadbuser",
    password = random_password.db_pass.result,
    host = aws_db_instance.zap_mariadb.address,
    port = aws_db_instance.zap_mariadb.port,
    dbname = aws_db_instance.zap_mariadb.db_name

  })
}


#DB user Credentials

resource "aws_secretsmanager_secret" "app_user_credentials" {
  name        = "appusercredentialsv1"
  recovery_window_in_days = 0
  description = "App user credentials for RDS MariaDB"
}

resource "aws_secretsmanager_secret_version" "user_credentials_version" {
  secret_id     = aws_secretsmanager_secret.app_user_credentials.id
  secret_string = jsonencode({
    username = "flaskuser",
    password = random_password.app_user_pass.result,

  })
}

# Project user system credentials

resource "aws_secretsmanager_secret" "project_user_secret" {
  name        = "projectusersecret"
  recovery_window_in_days = 0
  description = "Project user system password"
}

resource "aws_secretsmanager_secret_version" "proj_usr_secret_version" {
  secret_id     = aws_secretsmanager_secret.project_user_secret.id
  secret_string = jsonencode({
    password = random_password.proj_user_pass.result,

  })
}

# ZAP API Credentials

resource "aws_secretsmanager_secret" "zap_api_secret" {
  name        = "zap-api-keyv1"
  description = "OWASP ZAP API Key"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "zap_api_secret_value" {
  secret_id     = aws_secretsmanager_secret.zap_api_secret.id
  secret_string = jsonencode({
   api_key = random_password.zap_api_key.result
  })
}


# IAM Roles and Policies

# Your Flask EC2 needs permission to read those secrets:

#IAM Policy for the Secrets Manager 

resource "aws_iam_role_policy" "secrets_access" {
  role = aws_iam_role.ec2_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect   = "Allow",
        Action   = ["secretsmanager:GetSecretValue"],
        Resource = [
          aws_secretsmanager_secret.db_secret.arn,
          aws_secretsmanager_secret.zap_api_secret.arn,
          aws_secretsmanager_secret.app_user_credentials.arn,
          aws_secretsmanager_secret.project_user_secret.arn

        ]
      }
    ]
  })
}


#IAM Policy for the s3 template bucket

resource "aws_iam_role_policy" "s3_access" {
  role = aws_iam_role.ec2_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect   = "Allow",
        Action   = ["s3:GetObject",
                    "s3:GetObjectVersion"],
        Resource = ["arn:aws:s3:::indexandresultforflaskapp/templates/*",
                    "${aws_s3_bucket.app_files.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role" "ec2_role" {
  name = "flask-app-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "ec2.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "flask-ec2-profile"
  role = aws_iam_role.ec2_role.name
}


# Generate Randojn passwords

resource "random_password" "zap_api_key" {
  length  = 16
  special = true
}

resource "random_password" "db_pass" {
  length  = 16
  override_special = "_%+="
  special = true
}

resource "random_password" "app_user_pass" {
  length  = 16
  override_special = "_%+="
  special = true
}

resource "random_password" "proj_user_pass" {
  length  = 16
  special = true
}
###################################### 5. RDS Module (Multi-AZ RDS MariaDB database) ###################################################################################

#RDS Configuration

#Subnet Group

resource "aws_db_subnet_group" "mariadb_sub_group" {
      name       = "main"
      subnet_ids = [aws_subnet.private_subnet_3.id, aws_subnet.private_subnet_4.id]

      tags = {
          Name = "Mariadb subnet group"
      }
  }

# Creating a parameter group

resource "aws_db_parameter_group" "mariadbpg" {
      name   = "mariadb-params"
      family = "mariadb11.4"

  parameter {
      name  = "log_output"
      value = "FILE"
    }

 parameter {
      name  = "max_connections"
      value = "2"
    }
 }


resource "aws_db_instance" "zap_mariadb" {
  allocated_storage    = 10
  db_name              = "scan_results"
  engine               = "mariadb"
  engine_version       = "11.4"
  instance_class       = "db.t3.micro"
  username             = "mariadbuser"
  password             = random_password.db_pass.result
  #availability_zone = "ap-south-1a"
  multi_az             = true
  parameter_group_name = aws_db_parameter_group.mariadbpg.name
  db_subnet_group_name = aws_db_subnet_group.mariadb_sub_group.name
  vpc_security_group_ids = [aws_security_group.DB_sg.id]
  skip_final_snapshot     = true
  publicly_accessible     = false
  #deletion_protection     = false
  apply_immediately      = true
  backup_retention_period = 7

 }
 
output "rds_endpoint_address" {
  value = aws_db_instance.zap_mariadb.address
}

output "rds_endpoint_port" {
  value = aws_db_instance.zap_mariadb.port
}

output "rds_full_endpoint" {
  value = "${aws_db_instance.zap_mariadb.address}:${aws_db_instance.zap_mariadb.port}"
}
###################################### 6. Storage Module (S3 )###############################

# Create a private S3 bucket to store your project files
resource "aws_s3_bucket" "app_files" {
  bucket = "myzapflaskappfiles321"

  tags = {
    Name = "flask-app-files"
  }
}

resource "aws_s3_bucket_ownership_controls" "flask_files" {
  bucket = aws_s3_bucket.app_files.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

resource "aws_s3_bucket_acl" "files_acl" {
  depends_on = [aws_s3_bucket_ownership_controls.flask_files]

  bucket = aws_s3_bucket.app_files.id
  acl    = "private"
}

output "projectfiles_bucket_name" {
  value = aws_s3_bucket.app_files.bucket
}
# 2) Upload files

resource "aws_s3_object" "app_py" {
  bucket = aws_s3_bucket.app_files.id
  key    = "app.py"
  source = "${path.module}/app.py"
  etag   = filemd5("${path.module}/app.py")
}

resource "aws_s3_object" "wsgi_py" {
  bucket = aws_s3_bucket.app_files.id
  key    = "wsgi.py"
  source = "${path.module}/wsgi.py"
  etag   = filemd5("${path.module}/wsgi.py")
}


resource "aws_s3_object" "index_html" {
  bucket = aws_s3_bucket.app_files.id
  key    = "index.html"
  source = "${path.module}/templates/index.html"
  etag   = filemd5("${path.module}/templates/index.html")
}


resource "aws_s3_object" "results_html" {
  bucket = aws_s3_bucket.app_files.id
  key    = "results.html"
  source = "${path.module}/templates/results.html"
  etag   = filemd5("${path.module}/templates/results.html")
}


resource "aws_s3_object" "setup_sh" {
  bucket = aws_s3_bucket.app_files.id
  key    = "setup.sh"
  source = "${path.module}/setup.sh"
  etag   = filemd5("${path.module}/setup.sh")
  content_type = "text/x-sh"
}

resource "aws_s3_object" "requirements_txt" {
  bucket = aws_s3_bucket.app_files.id
  key    = "requirements.txt"
  source = "${path.module}/requirements.txt"
  etag   = filemd5("${path.module}/requirements.txt")
}


resource "aws_s3_object" "gunicorn_service" {
  bucket = aws_s3_bucket.app_files.id
  key    = "gunicorn.service"
  source = "${path.module}/systemd/gunicorn.service"
  etag   = filemd5("${path.module}/systemd/gunicorn.service")
}

resource "aws_s3_object" "zaproxy_service" {
  bucket = aws_s3_bucket.app_files.id
  key    = "zaproxy.service"
  source = "${path.module}/systemd/zaproxy.service"
  etag   = filemd5("${path.module}/systemd/zaproxy.service")
}

###################################### 6. Monitoring Module (CloudWatch, CloudTrail, GuardDuty, Security Hub )###############################

###################################### 7. Provider Module ###################################################################################

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
      region = "ap-south-1"
      secret_key = var.my_secret_key
      access_key = var.my_access_key
    }

###########################   testing ec2 instance connect endpoint ################

#security group

resource "aws_security_group" "eic_sg" {
  name        = "eic-endpoint-sg"
  description = "Security group for EC2 Instance Connect Endpoint"
  vpc_id      = aws_vpc.main_vpc.id

  egress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = { Name = "eic-endpoint-sg" }
}



#endpoint

resource "aws_ec2_instance_connect_endpoint" "eic" {
  subnet_id          = aws_subnet.public_subnet_1.id
  security_group_ids = [aws_security_group.eic_sg.id]

  tags = {
    Name = "eic-endpoint"
  }
}