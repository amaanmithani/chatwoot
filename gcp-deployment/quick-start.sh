#!/bin/bash
# Quick start script for Chatwoot on GCP
# Run this on your local machine (not on the VM)

set -e

echo "=========================================="
echo "Chatwoot GCP Quick Deploy"
echo "=========================================="
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI not found. Please install it first:"
    echo "   https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Get project ID
echo "Enter your GCP Project ID:"
read PROJECT_ID
gcloud config set project $PROJECT_ID

# Get region
echo ""
echo "Select region (press Enter for us-central1):"
read REGION
REGION=${REGION:-us-central1}
ZONE="${REGION}-a"

# Get machine type
echo ""
echo "Select machine type:"
echo "1) e2-micro (1GB RAM, FREE TIER - slower)"
echo "2) e2-small (2GB RAM, ~$13/month - recommended)"
read -p "Choice [1-2]: " MACHINE_CHOICE

case $MACHINE_CHOICE in
    1) MACHINE_TYPE="e2-micro" ;;
    2) MACHINE_TYPE="e2-small" ;;
    *) MACHINE_TYPE="e2-small" ;;
esac

echo ""
echo "Creating VM with:"
echo "  Project: $PROJECT_ID"
echo "  Region: $REGION"
echo "  Zone: $ZONE"
echo "  Machine: $MACHINE_TYPE"
echo ""
read -p "Continue? (y/n): " CONFIRM

if [ "$CONFIRM" != "y" ]; then
    echo "Aborted."
    exit 0
fi

# Create VM
echo ""
echo "Creating VM instance..."
gcloud compute instances create chatwoot-vm \
    --zone=$ZONE \
    --machine-type=$MACHINE_TYPE \
    --image-family=ubuntu-2204-lts \
    --image-project=ubuntu-os-cloud \
    --boot-disk-size=30GB \
    --boot-disk-type=pd-standard \
    --tags=http-server,https-server \
    --metadata=startup-script='#!/bin/bash
apt-get update
apt-get install -y curl
'

# Create firewall rule
echo ""
echo "Creating firewall rule..."
gcloud compute firewall-rules create allow-chatwoot \
    --allow=tcp:3000 \
    --source-ranges=0.0.0.0/0 \
    --description="Allow Chatwoot web access" || echo "Firewall rule may already exist"

# Get external IP
echo ""
echo "Getting VM external IP..."
EXTERNAL_IP=$(gcloud compute instances describe chatwoot-vm --zone=$ZONE --format='get(networkInterfaces[0].accessConfigs[0].natIP)')

echo ""
echo "=========================================="
echo "VM Created Successfully!"
echo "=========================================="
echo ""
echo "External IP: $EXTERNAL_IP"
echo ""
echo "Next steps:"
echo "1. SSH into the VM:"
echo "   gcloud compute ssh chatwoot-vm --zone=$ZONE"
echo ""
echo "2. Run the setup script:"
echo "   curl -o setup.sh https://raw.githubusercontent.com/YOUR_REPO/main/gcp-deployment/startup-script.sh"
echo "   chmod +x setup.sh"
echo "   ./setup.sh"
echo ""
echo "3. Or manually copy the deployment files and follow DEPLOYMENT_GUIDE.md"
echo ""
echo "Your Chatwoot URL will be: http://$EXTERNAL_IP:3000"
echo ""
