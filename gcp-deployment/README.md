# Chatwoot GCP Deployment Files

This directory contains all files needed to deploy Chatwoot on Google Cloud Platform.

## Files Overview

- **DEPLOYMENT_GUIDE.md** - Complete step-by-step deployment guide
- **docker-compose.gcp.yaml** - Docker Compose configuration optimized for GCP
- **.env.gcp** - Environment variables template
- **startup-script.sh** - Automated setup script for the VM
- **quick-start.sh** - Quick deployment script (run from local machine)
- **nginx-chatwoot.conf** - Nginx reverse proxy configuration (optional)

## Quick Start

### Option 1: Automated (Recommended)

1. Run the quick start script from your local machine:
   ```bash
   chmod +x quick-start.sh
   ./quick-start.sh
   ```

2. SSH into the created VM and run setup:
   ```bash
   gcloud compute ssh chatwoot-vm --zone=us-central1-a
   curl -o setup.sh https://raw.githubusercontent.com/YOUR_REPO/main/gcp-deployment/startup-script.sh
   chmod +x setup.sh
   ./setup.sh
   ```

3. Configure environment variables:
   ```bash
   cd /opt/chatwoot
   sudo nano .env
   ```

4. Start Chatwoot:
   ```bash
   sudo docker-compose up -d
   ```

### Option 2: Manual

Follow the complete guide in **DEPLOYMENT_GUIDE.md**

## Minimum Requirements

- **Free Tier**: e2-micro (1GB RAM, 0.25-1 vCPU)
- **Recommended**: e2-small (2GB RAM, 2 vCPU) - ~$13/month
- **Storage**: 30GB standard persistent disk
- **OS**: Ubuntu 22.04 LTS

## Cost Estimate

- **Free Tier**: $0/month (e2-micro in eligible regions)
- **Recommended**: ~$13-15/month (e2-small)

## Support

For detailed instructions, see **DEPLOYMENT_GUIDE.md**
