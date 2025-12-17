
from flask import Flask, render_template_string, request, redirect, url_for, send_from_directory
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy import func
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker
from zapv2 import ZAPv2
import sys
import os
import time
from datetime import datetime
from dotenv import load_dotenv
from urllib.parse import quote_plus
import boto3
import json
sys.path.append('/home/chada/zapproject/zapvenv/lib/python3.13/site-packages')


# create an independent session to AWS services
session = boto3.session.Session()

# create a Secrets Manager client for the ap-south-1 region.This client is used to fetch secrets securely
client = session.client(service_name="secretsmanager", region_name="ap-south-1")

# Fetche the secret value from AWS Secrets Manager and Parse the returned JSON string into a Python dictionary.
def get_secret(secret_name):
    response = client.get_secret_value(SecretId=secret_name)
    return json.loads(response["SecretString"])

# calling RDS creds & API key from Secrets Manager

rds_secret = get_secret("zap_rds_secret")
zap_secret = get_secret("zap_api_secret")
app_user_credentials= get_secret("app_user_credentials")

#...........................................

sudo mkdir -p /etc/myflaskapp

env_vars = {
    "DB_USER": rds_secret.get("username"),
    "DB_PASS": rds_secret.get("password"),
    "APP_USER": app_user_credentials.get("username" , os.getenv("APP_USER", "flaskuser")),
    "USER_PASS": app_user_credentials.get("password"),
    "DB_HOST": rds_secret.get("host", os.getenv("DB_HOST", "fallback-endpoint")),
    "DB_NAME": rds_secret.get("dbname", os.getenv("DB_NAME", "scan_results")),
    "API_KEY": zap_secret.get("api_key"),
    "ZAP_HOST": os.getenv("ZAP_HOST", "127.0.0.1"),
    "ZAP_PORT": os.getenv("ZAP_PORT", "8080"),
    "REPORT_DIR": os.getenv("REPORT_DIR", "/home/chada/zapproject/reports"),
    "SCRIPTS_DIR": os.getenv("SCRIPTS_DIR", "/home/chada/zapproject/scripts"),
    "TEMPLATES_DIR":os.getenv("TEMPLATES_DIR", "/home/chada/zapproject/templates"),
    "ENV_DIR": os.getenv("ENV_DIR", "/etc/myflaskapp")
}


# Write to .env file
with open("/etc/myflaskapp/.env", "w") as f:
    for key, value in env_vars.items():
        f.write(f"{key}={value}\n")

print(".env file created successfully!")
      
load_dotenv("/etc/myflaskapp/.env")
#.......................................................

DATABASE_URL = f"mariadb+pymysql://{DB_USER}:{DB_PASS}@{DB_HOST}/{DB_NAME}"

#config

app.config['API_KEY'] = API_KEY
app.config['SQLALCHEMY_DATABASE_URI'] = f"mariadb+pymysql://{DB_USER}:{DB_PASS}@{DB_HOST}/{DB_NAME}"
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
db = SQLAlchemy(app)
zap = ZAPv2(apikey=app.config['API_KEY'])
           
os.makedirs(REPORT_DIR, exist_ok=True)
os.makedirs(TEMPLATES_DIR, exist_ok=True)
os.makedirs(SCRIPTS_DIR, exist_ok=True)

# Init SQLAlchemy
engine = create_engine(DATABASE_URL, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine)
Base.metadata.create_all(bind=engine)




class scanner_results(db.Model):
    __tablename__ = "zap_scan"
    id = db.Column(db.Integer, primary_key=True)
    target_url = db.Column(db.String(255))
    risk= db.Column(db.String(50))
    alert = db.Column(db.String(255))
    description = db.Column(db.Text)
    solution = db.Column(db.Text)
    scanned_at = db.Column(db.DateTime(timezone=True))


#Using Python and SQL Alchemy to run SQL script


create_user_sql = text("""
    CREATE USER IF NOT EXISTS :user@'%' IDENTIFIED BY :password;
    GRANT ALL PRIVILEGES ON *.* TO :user@'%';
    FLUSH PRIVILEGES;
""")

create_table_sql = text("""
    CREATE TABLE IF NOT EXISTS zap_scan (
            id INT AUTO_INCREMENT PRIMARY KEY,
            target_url VARCHAR(255),
            risk VARCHAR(50),
            alert VARCHAR(255),
            description TEXT,
            solution TEXT,
            scanned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );
""")

def initialize_database():
    with engine.connect() as conn:
       conn.execute(create_user_sql, {"user":APP_USER , "password":USER_PASS})
       conn.execute(create_table_sql)
       conn.commit()

#routes section

@app.before_first_request
def setup():
    try:
        initialize_database()
        print("✅ Database user and table setup complete.")
    except Exception as e:
        print(f"❌ Database setup failed: {e}")

@app.route('/',methods=['GET', 'POST'])
def index():

    if request.method == 'POST':
        target_url = request.form['url']
        return redirect(url_for('scan', target_url=target_url))
    return render_template('index.html')

@app.route('/scan')
def scan():
    zap.core.new_session(name=None, overwrite=True)
    target_url = request.args.get('target_url')
    print(target_url)
    time.sleep(2)

    # Access the URL
    zap.urlopen(target_url)
    time.sleep(2)

    # Save report
    filename = f"{target_url.replace('http://', '').replace('https://', '').replace('/', '_')}_report.html"
    report_path = os.path.join(REPORT_DIR, filename)
    with open(report_path, 'w', encoding='utf-8') as f:
        f.write(zap.core.htmlreport())


    # Save to DB
    result = scanner_results(target_url=target_url)
    db.session.add(result)
    db.session.commit()
    return render_template('results.html', report_name=filename)

@app.route('/download/<report_name>')
def download(report_name):
    return send_from_directory(REPORT_DIR, report_name, as_attachment=True)

# --- MAIN ---
if __name__ == '__main__':
    with app.app_context():
        db.create_all()
    app.run(host='0.0.0.0', port=5000, debug=True)