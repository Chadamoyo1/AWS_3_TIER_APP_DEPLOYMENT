#!/bin/bash
# ==============================================================
#  Automated Setup Script for Flask + ZAP + Gunicorn
#  Tested on Ubuntu (AWS EC2 Instance)
# ==============================================================

set -e  # Exit on error
set -o pipefail

#1----------------------------------------------------------------------------------creating variables
# --- CONFIGURABLE VARIABLES ---

ENV_DIR="/etc/myflaskapp"

# --- COLORS ---
GREEN='\033[0;32m'
NC='\033[0m' # No Color
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
RESET="\e[0m"

echo -e "${YELLOW}=== 4.  Updating System and Installing Dependencies ===${RESET}"

sudo apt update -y
apt update
DEBIAN_FRONTEND=noninteractive
apt install -y python3 python3-venv python3-pip openjdk-17-jdk curl wget ca-certificates aws-cli ec2-instance-connect

--------------------------------------Creating project user
echo -e "${YELLOW}=== 1. Creating New Project User ===${RESET}"

PROJECT_USER = "chada"

SECRET=$(aws secretsmanager get-secret-value --secret-id project_user_secret --query SecretString --output text --region ap-south-1)
PASSWORD=$(echo $SECRET | jq -r .password)

# --- Create user and home directory ---
echo -e "${YELLOW}Creating user '$PROJECT_USER'...${RESET}"

sudo useradd -m -s /bin/bash "$PROJECT_USER"

# --- Set password ---
echo "${PROJECT_USER}:${PASSWORD}" | sudo chpasswd

#3--------------------------------------------------------------------------------------------------Creating a project directory

echo -e "${YELLOW}=== 3. Creating a project Directory===${RESET}"


# --- Create project directory ---
PROJECT_DIR="/home/${PROJECT_USER}/zapproject"
echo -e "${YELLOW}Creating project directory at ${PROJECT_DIR}...${RESET}"
sudo mkdir -p "$PROJECT_DIR"

echo 'Adding user  {PROJECT_USER} to suddoers.........'

SUDOERS_D_FILE="/etc/sudoers.d/${PROJECT_USER}"

# Create a new sudoers file for the user
sudo touch "${SUDOERS_D_FILE}"
sudo chmod 0440 "${SUDOERS_D_FILE}" # Set appropriate permissions

# Add the user's sudo rule to the new file
echo "${PROJECT_USER} ALL=(ALL:ALL) ALL" | sudo tee "${SUDOERS_D_FILE}"

# --- Summary ---
echo -e "\n${GREEN}User and project directory setup complete!${RESET}"    
echo "==========================================="
echo "Username:     $PROJECT_USER"
echo "Project Dir:  $PROJECT_DIR"
echo "==========================================="





#4----------------------------------------------------------------------------------------------------Updating System and Installing Dependencies


echo "ZAP installation"

echo "Fetching latest OWASP ZAP release URL..."
LATEST_URL=$(curl -s https://api.github.com/repos/zaproxy/zaproxy/releases/latest \
  | grep "browser_download_url.*Linux.tar.gz" \
  | cut -d '"' -f 4)

if [ -z "$LATEST_URL" ]; then
  echo "Failed to retrieve ZAP download URL."
  exit 1
fi

if [ -d "/opt/ZAP_*" ]; then
  echo "ZAP already installed. Skipping..."
else
  echo "➡  Downloading ZAP from $LATEST_URL ..."
  wget -q "$LATEST_URL" -O /tmp/ZAP_Linux.tar.gz || {
  echo "Failed to download ZAP. Check network or URL."; exit 1;
  }

  echo "Extracting ZAP..."
  sudo tar -xzf "/tmp/ZAP_Linux.tar.gz" -C "/opt"
  sudo chmod +x /opt/ZAP_*/zap.sh
  sudo ln -sf /opt/ZAP_*/zap.sh /usr/local/bin/zap
  # download & extract here
fi
echo "Downloading ZAP from $LATEST_URL ..."
wget -q "$LATEST_URL" -O /tmp/ZAP_Linux.tar.gz || {
  echo "Failed to download ZAP. Check network or URL."; exit 1;
}

echo "Extracting ZAP..."
sudo tar -xzf "/tmp/ZAP_Linux.tar.gz" -C "/opt"
sudo chmod +x /opt/ZAP_*/zap.sh
sudo ln -sf /opt/ZAP_*/zap.sh /usr/local/bin/zap
echo "ZAP installation complete."

echo -e "\n${GREEN}System update and dependencies installation complete!${RESET}"

#6----------------------------------------------------------------------------Setting file ownership and permisions

echo -e "${YELLOW}=== 6. Setting Permissions ===${NC}"

REPORT_DIR=/home/chada/zapproject/reports
sudo mkdir -p "${REPORT_DIR}"

TEMPLATES_DIR=/home/chada/zapproject/templates
sudo mkdir -p "${TEMPLATES_DIR}"

SCRIPTS_DIR=/home/chada/zapproject/scripts
sudo mkdir -p "${SCRIPTS_DIR}"

ENV_DIR=/etc/myflaskapp/
sudo mkdir -p "${SCRIPTS_DIR}"

sudo chown -R "${PROJECT_USER}":www-data "${PROJECT_DIR}"
sudo chmod -R 775 "${PROJECT_DIR}"
sudo chmod 775 /home/${PROJECT_USER}

sudo chown -R "${PROJECT_USER}":www-data /usr/local/bin/
sudo chmod 775 /usr/local/bin/zap

sudo chown -R "${PROJECT_USER}":www-data /opt/ZAP_*/

sudo mkdir -p /var/www/.ZAP
sudo chown -R www-data:www-data /var/www/.ZAP
sudo chmod -R 775 /var/www/.ZAP

sudo chmod 640 "$ENV_DIR/.env"
sudo chown -R chada:www-data /etc/myflaskapp/

#......................................................................

aws s3 cp s3://myzapflaskappfiles321/flaskapp.py /home/chada/zapproject/app.py
aws s3 cp s3://myzapflaskappfiles321/wsgi.py /home/chada/zapproject/wsgi.py
aws s3 cp s3://myzapflaskappfiles321/zaproxy.service /home/chada/zapproject/templates/index.html
aws s3 cp s3://myzapflaskappfiles321/zaproxy.service /home/chada/zapproject/templates/results.html
aws s3 cp s3://myzapflaskappfiles321/requirements.txt /home/chada/zapproject/requirements.txt
aws s3 cp s3://myzapflaskappfiles321/gunicorn.service /etc/systemd/system/gunicorn.service
aws s3 cp s3://myzapflaskappfiles321/zaproxy.service /etc/systemd/system/zaproxy.service

#8-----------------------------------------------------------------------------------Creating Python Virtual environment and pip install requirements.txt
echo -e "${YELLOW}=== 10. Creating Python Virtual Environment ===${NC}"
sudo -u "${PROJECT_USER}" bash -c "
cd ${PROJECT_DIR}
python3 -m venv zapvenv
source zapvenv/bin/activate
if [ -f requirements.txt ]; then
  pip install -r requirements.txt
fi
deactivate
"

#10-------------------------------------------------------------------------------------Reloading and Enabling services
echo -e "${YELLOW}=== 15. Reloading and Enabling Services ===${RESET}"
sudo systemctl daemon-reload
sudo systemctl enable --now zaproxy.service
sudo systemctl enable --now gunicorn.service