## Overview
This project implements an Automated Web Application Security Scanner deployed within a secure, production-grade AWS 3-Tier architecture.
It integrates Infrastructure as Code (IaC) with Terraform to ensure repeatable, auditable, and compliant deployments.
The focus is on:
* Scalability — Using load balancing and auto scaling.
* Security — Defence-in-depth architecture and AWS-native security services.
* High Availability — Multi-AZ design with fault tolerance.
* Automation — fully automated provisioning and monitoring using 
## Terraform and AWS services.
### Key Features
* Multi-AZ availability for resilience  
* Public/Private subnet isolation
* NAT Gateway for secure outbound access  
* Application Load Balancer (ALB) for traffic distribution and HTTPS termination
* Auto Scaling for elasticity  


## AWS Infrastructure Components
### Networking
* VPC – Isolated network for the 3-tier architecture.
* Subnets – Separate public and private subnets across two Availability Zones.
* Routing Tables – Configured for controlled traffic flow between tiers 
* Internet Gateway – Provides outbound access for public subnets.
* NAT Gateway – Allows private subnets secure outbound internet access.
* Security Groups – Strictly controlled inbound/outbound rules per tier.
### Compute Layer
* EC2 Instances for the Web and Application tiers.
* Auto Scaling Groups (ASG) ensure elasticity based on demand for application layer EC2 instances
* Application Load Balancer (ALB) distributes traffic evenly and supports HTTPS termination.

### Database Layer
* Amazon RDS (MariaDB) deployed in private subnets.
* Multi-AZ enabled for high availability.
* Automatic backups and encryption (KMS).
## Infrastructure as Code (Terraform)
The entire AWS environment is provisioned using **Terraform** to ensure:
•	Consistent, repeatable deployments  
•	Version-controlled infrastructure
•	Automated teardown and re-deployments  

## Security Architecture

### Network Layer	
* VPC isolation
* Private subnets for app & DB tiers
* Security Groups
* NACLs
* Restricted CIDR ranges

### Identity & Access	
* IAM roles for least privilege
* Instance profiles
* Restricted access 

### Secrets Management	
* AWS Secrets Manager securely stores DB credentials ,
* API keys and user passwords for application tier EC2 Linux instances
Encryption

### Data protection	
* S3 and RDS encryption using KM


## Deployment Instructions
### Preequisites
* AWS CLI configured (`aws configure`)
* Terraform >= 1.5.0
* IAM user or role with sufficient permissions
* Existing AWS keypair for SSH access

---
#### 1. Initialise
* terraform init

#### 2. Validate configuration

* terraform validate

#### 3. Review plan
* terraform plan -out=tfplan

#### 4. Apply
* terraform apply "tfplan"

#### 5. Destroy (optional)
* terraform destroy
---

## Automated Web Security Scanning
### The web scanner automates:
* Reconnaissance of target URLs
* Vulnerability scanning-Limited to passive scanning so that our testing will not break any application (Cross Site Scripting (XSS) and data injection etc.)
* Report generation (HTML)


