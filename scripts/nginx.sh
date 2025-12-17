#!/bin/bash
sudo apt update -y
sudo apt install nginx ec2-instance-connect dnsutils -y
sudo systemctl start nginx
              
ALB_DNS="${aws_lb.appvulscan_internal_alb.dns_name}"

sudo tee /etc/nginx/sites-available/zapnginx > /dev/null <<EOL
    upstream flask_upstream {
    server ${ALB_DNS}:8000; 
    }
    server {
            listen 80;
            server_name _;

            location / {
                proxy_set_header Host $host;
                proxy_set_header X-Real-IP $remote_addr;
                proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                proxy_set_header X-Forwarded-Proto $scheme;
                proxy_buffering off;
                proxy_pass http://flask_upstream;
            }
    }

    EOL  
sudo ln -sf /etc/nginx/sites-available/zapnginx /etc/nginx/sites-enabled/
sudo rm /etc/nginx/sites-available/default
sudo rm /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx
sudo systemctl enable nginx



