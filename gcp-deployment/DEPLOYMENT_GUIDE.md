# Chatwoot GCP Deployment Guide

Complete guide to deploy Chatwoot on Google Cloud Platform's free tier for 2-6 users.

## Prerequisites

- Google Cloud Platform account (with free trial credits or free tier)
- Basic command line knowledge
- A domain name (optional, can use IP address for testing)

## Step 1: Create GCP Compute Engine VM

### Using GCP Console (Web UI)

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Navigate to **Compute Engine** > **VM instances**
3. Click **Create Instance**
4. Configure the instance:
   - **Name**: `chatwoot-vm`
   - **Region**: Choose closest to your users (e.g., `us-central1`)
   - **Zone**: Any (e.g., `us-central1-a`)
   - **Machine configuration**:
     - **Series**: E2
     - **Machine type**: `e2-small` (2 vCPU, 2GB RAM) - Recommended
     - Or `e2-micro` (0.25-1 vCPU, 1GB RAM) - Free tier but slower
   - **Boot disk**:
     - Click **Change**
     - **Operating system**: Ubuntu
     - **Version**: Ubuntu 22.04 LTS
     - **Boot disk type**: Standard persistent disk
     - **Size**: 30 GB (free tier limit)
   - **Firewall**:
     - ✅ Allow HTTP traffic
     - ✅ Allow HTTPS traffic

5. Click **Create**

### Using gcloud CLI (Alternative)

```bash
# Set your project
gcloud config set project YOUR_PROJECT_ID

# Create VM instance
gcloud compute instances create chatwoot-vm \
  --zone=us-central1-a \
  --machine-type=e2-small \
  --image-family=ubuntu-2204-lts \
  --image-project=ubuntu-os-cloud \
  --boot-disk-size=30GB \
  --boot-disk-type=pd-standard \
  --tags=http-server,https-server
```

## Step 2: Configure Firewall Rules

```bash
# Allow port 3000 for Chatwoot
gcloud compute firewall-rules create allow-chatwoot \
  --allow=tcp:3000 \
  --source-ranges=0.0.0.0/0 \
  --description="Allow Chatwoot web access"
```

Or via Console:
1. Go to **VPC Network** > **Firewall**
2. Click **Create Firewall Rule**
3. Name: `allow-chatwoot`
4. Targets: All instances in the network
5. Source IP ranges: `0.0.0.0/0`
6. Protocols and ports: `tcp:3000`
7. Click **Create**

## Step 3: Connect to Your VM

### Via Console (Browser SSH)
1. Go to **Compute Engine** > **VM instances**
2. Click **SSH** button next to your instance

### Via gcloud CLI
```bash
gcloud compute ssh chatwoot-vm --zone=us-central1-a
```

## Step 4: Run the Setup Script

Once connected to your VM:

```bash
# Download the setup script
curl -o setup.sh https://raw.githubusercontent.com/YOUR_REPO/gcp-deployment/startup-script.sh

# Make it executable
chmod +x setup.sh

# Run the setup
./setup.sh
```

Or manually run these commands:

```bash
# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Create deployment directory
sudo mkdir -p /opt/chatwoot
cd /opt/chatwoot
```

## Step 5: Configure Environment Variables

```bash
# Navigate to deployment directory
cd /opt/chatwoot

# Create .env file
sudo nano .env
```

Copy the contents from `.env.gcp` and update these critical values:

### Generate Secrets

```bash
# Generate SECRET_KEY_BASE (64 characters)
openssl rand -hex 64

# Generate encryption keys (32 characters each)
openssl rand -hex 32  # ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY
openssl rand -hex 32  # ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY
openssl rand -hex 32  # ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT

# Generate database password
openssl rand -base64 32
```

### Minimal .env Configuration

```bash
# Security (use generated values above)
SECRET_KEY_BASE=your_generated_64_char_hex
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=your_generated_32_char_hex
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=your_generated_32_char_hex
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=your_generated_32_char_hex

# Get your VM's external IP from GCP console
FRONTEND_URL=http://YOUR_VM_EXTERNAL_IP:3000

# Database
POSTGRES_HOST=postgres
POSTGRES_DATABASE=chatwoot_production
POSTGRES_USERNAME=chatwoot
POSTGRES_PASSWORD=your_generated_password

# Redis
REDIS_URL=redis://redis:6379

# Rails
RAILS_ENV=production
ENABLE_ACCOUNT_SIGNUP=true

# Email (optional for testing, but recommended)
MAILER_SENDER_EMAIL=Chatwoot <noreply@yourdomain.com>
SMTP_ADDRESS=smtp.gmail.com
SMTP_PORT=587
SMTP_USERNAME=your-email@gmail.com
SMTP_PASSWORD=your-gmail-app-password
SMTP_AUTHENTICATION=plain
SMTP_ENABLE_STARTTLS_AUTO=true
```

**Note**: For Gmail SMTP, you need to create an [App Password](https://support.google.com/accounts/answer/185833).

## Step 6: Download Docker Compose File

```bash
cd /opt/chatwoot

# Download the docker-compose file
sudo curl -o docker-compose.yaml https://raw.githubusercontent.com/YOUR_REPO/gcp-deployment/docker-compose.gcp.yaml
```

Or create it manually using the `docker-compose.gcp.yaml` content.

## Step 7: Start Chatwoot

```bash
cd /opt/chatwoot

# Pull the latest images
sudo docker-compose pull

# Start services
sudo docker-compose up -d

# Check status
sudo docker-compose ps

# View logs
sudo docker-compose logs -f
```

## Step 8: Initialize Database

The database will be automatically initialized on first run. Wait for the rails container to complete setup (check logs):

```bash
sudo docker-compose logs -f rails
```

Look for: `Listening on http://0.0.0.0:3000`

## Step 9: Access Chatwoot

1. Get your VM's external IP:
   ```bash
   curl ifconfig.me
   ```
   Or check in GCP Console under VM instances.

2. Open browser: `http://YOUR_VM_EXTERNAL_IP:3000`

3. Create your first account (if `ENABLE_ACCOUNT_SIGNUP=true`)

## Step 10: Create First Admin User (Alternative)

If you disabled signups, create admin via console:

```bash
sudo docker-compose exec rails bundle exec rails console

# In Rails console:
account = Account.create!(name: 'My Company')
user = User.create!(
  email: 'admin@example.com',
  password: 'SecurePassword123!',
  password_confirmation: 'SecurePassword123!',
  name: 'Admin User'
)
AccountUser.create!(account: account, user: user, role: :administrator)
exit
```

## Useful Commands

### View Logs
```bash
# All services
sudo docker-compose logs -f

# Specific service
sudo docker-compose logs -f rails
sudo docker-compose logs -f sidekiq
sudo docker-compose logs -f postgres
```

### Restart Services
```bash
# Restart all
sudo docker-compose restart

# Restart specific service
sudo docker-compose restart rails
```

### Stop/Start
```bash
# Stop all services
sudo docker-compose down

# Start all services
sudo docker-compose up -d
```

### Update Chatwoot
```bash
cd /opt/chatwoot
sudo docker-compose pull
sudo docker-compose up -d
```

### Database Backup
```bash
# Backup
sudo docker-compose exec postgres pg_dump -U chatwoot chatwoot_production > backup.sql

# Restore
sudo docker-compose exec -T postgres psql -U chatwoot chatwoot_production < backup.sql
```

### Check Resource Usage
```bash
# Docker stats
sudo docker stats

# System resources
free -h
df -h
```

## Troubleshooting

### Container keeps restarting
```bash
# Check logs
sudo docker-compose logs rails

# Common issues:
# - Missing environment variables
# - Database connection failed
# - Out of memory
```

### Out of Memory (e2-micro)
If using e2-micro (1GB RAM), you may need to:

1. Add swap space:
```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

2. Reduce Sidekiq concurrency in `.env`:
```bash
SIDEKIQ_CONCURRENCY=1
```

### Can't access from browser
1. Check firewall rules in GCP
2. Verify service is running: `sudo docker-compose ps`
3. Check if port is listening: `sudo netstat -tlnp | grep 3000`

### Database connection errors
1. Check postgres is running: `sudo docker-compose ps postgres`
2. Verify credentials in `.env` match docker-compose.yaml
3. Check postgres logs: `sudo docker-compose logs postgres`

## Security Recommendations

### For Production Use:

1. **Use HTTPS**: Set up SSL with Let's Encrypt
   ```bash
   # Install Nginx
   sudo apt-get install nginx certbot python3-certbot-nginx
   
   # Configure reverse proxy (see nginx config below)
   # Get SSL certificate
   sudo certbot --nginx -d yourdomain.com
   ```

2. **Change default port**: Use Nginx reverse proxy instead of exposing port 3000

3. **Restrict firewall**: Only allow necessary ports

4. **Regular backups**: Set up automated database backups

5. **Update regularly**: Keep Chatwoot and system packages updated

6. **Strong passwords**: Use strong, unique passwords for all services

7. **Disable signup**: Set `ENABLE_ACCOUNT_SIGNUP=false` after creating accounts

## Nginx Reverse Proxy (Optional)

Create `/etc/nginx/sites-available/chatwoot`:

```nginx
server {
    listen 80;
    server_name yourdomain.com;

    location / {
        proxy_pass http://localhost:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

Enable and restart:
```bash
sudo ln -s /etc/nginx/sites-available/chatwoot /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

## Cost Estimation

### Free Tier (e2-micro)
- **Compute**: 1 e2-micro instance (free in us-central1, us-west1, us-east1)
- **Storage**: 30GB standard persistent disk (free)
- **Network**: 1GB egress per month (free)
- **Total**: $0/month (within free tier limits)

### Recommended (e2-small)
- **Compute**: ~$13/month
- **Storage**: 30GB standard persistent disk (free)
- **Network**: 1GB egress per month (free), then $0.12/GB
- **Total**: ~$13-15/month

## Support

- Chatwoot Docs: https://www.chatwoot.com/docs
- Community: https://chatwoot.com/community
- GitHub: https://github.com/chatwoot/chatwoot

## Next Steps

1. Configure email channels
2. Set up integrations (Slack, WhatsApp, etc.)
3. Customize branding
4. Create teams and assign agents
5. Set up automation rules
6. Configure CSAT surveys

Enjoy your Chatwoot installation! 🎉
