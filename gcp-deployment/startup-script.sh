#!/bin/bash
set -e

echo "=========================================="
echo "Chatwoot GCP Deployment Setup"
echo "=========================================="

# Update system
echo "Updating system packages..."
sudo apt-get update
sudo apt-get upgrade -y

# Install Docker
echo "Installing Docker..."
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    sudo usermod -aG docker $USER
    rm get-docker.sh
else
    echo "Docker already installed"
fi

# Install Docker Compose
echo "Installing Docker Compose..."
if ! command -v docker-compose &> /dev/null; then
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
else
    echo "Docker Compose already installed"
fi

# Create deployment directory
echo "Creating deployment directory..."
mkdir -p /opt/chatwoot
cd /opt/chatwoot

# Download docker-compose file
echo "Downloading Chatwoot configuration..."
if [ ! -f docker-compose.yaml ]; then
    cat > docker-compose.yaml << 'EOF'
version: '3.8'

services:
  postgres:
    image: postgres:16-alpine
    restart: always
    volumes:
      - postgres_data:/var/lib/postgresql/data
    environment:
      - POSTGRES_DB=chatwoot_production
      - POSTGRES_USER=chatwoot
      - POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U chatwoot"]
      interval: 10s
      timeout: 5s
      retries: 5
    mem_limit: 256m
    networks:
      - chatwoot

  redis:
    image: redis:7-alpine
    restart: always
    command: redis-server --maxmemory 128mb --maxmemory-policy allkeys-lru
    volumes:
      - redis_data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5
    mem_limit: 128m
    networks:
      - chatwoot

  rails:
    image: chatwoot/chatwoot:latest
    restart: always
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    ports:
      - "3000:3000"
    env_file: .env
    environment:
      - NODE_ENV=production
      - RAILS_ENV=production
      - INSTALLATION_ENV=docker
      - RAILS_LOG_TO_STDOUT=true
    volumes:
      - storage_data:/app/storage
    entrypoint: docker/entrypoints/rails.sh
    command: ['bundle', 'exec', 'rails', 's', '-p', '3000', '-b', '0.0.0.0']
    mem_limit: 512m
    networks:
      - chatwoot

  sidekiq:
    image: chatwoot/chatwoot:latest
    restart: always
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    env_file: .env
    environment:
      - NODE_ENV=production
      - RAILS_ENV=production
      - INSTALLATION_ENV=docker
      - SIDEKIQ_CONCURRENCY=2
      - RAILS_LOG_TO_STDOUT=true
    volumes:
      - storage_data:/app/storage
    command: ['bundle', 'exec', 'sidekiq', '-C', 'config/sidekiq.yml']
    mem_limit: 256m
    networks:
      - chatwoot

volumes:
  postgres_data:
  redis_data:
  storage_data:

networks:
  chatwoot:
    driver: bridge
EOF
fi

# Create .env file if it doesn't exist
if [ ! -f .env ]; then
    echo "Creating .env file..."
    cat > .env << 'EOF'
# IMPORTANT: Replace these values before starting!
SECRET_KEY_BASE=CHANGE_ME
ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY=CHANGE_ME
ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY=CHANGE_ME
ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT=CHANGE_ME
POSTGRES_PASSWORD=CHANGE_ME
FRONTEND_URL=http://localhost:3000
RAILS_ENV=production
ENABLE_ACCOUNT_SIGNUP=true
EOF
    echo ""
    echo "⚠️  IMPORTANT: Edit /opt/chatwoot/.env with your configuration!"
    echo "   Run: sudo nano /opt/chatwoot/.env"
fi

# Configure firewall
echo "Configuring firewall..."
sudo ufw allow 22/tcp
sudo ufw allow 3000/tcp
echo "y" | sudo ufw enable || true

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Edit the .env file: sudo nano /opt/chatwoot/.env"
echo "2. Generate secrets (see instructions below)"
echo "3. Start Chatwoot: cd /opt/chatwoot && sudo docker-compose up -d"
echo "4. Check logs: sudo docker-compose logs -f"
echo "5. Access at: http://YOUR_VM_IP:3000"
echo ""
echo "Generate secrets with:"
echo "  openssl rand -hex 64  # for SECRET_KEY_BASE"
echo "  openssl rand -hex 32  # for encryption keys"
echo "  openssl rand -base64 32  # for POSTGRES_PASSWORD"
echo ""
