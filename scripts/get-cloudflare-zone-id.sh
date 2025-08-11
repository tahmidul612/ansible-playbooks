#!/bin/bash
# Helper script to get Cloudflare Zone ID and test API token

echo "Cloudflare DNS-01 Setup Helper"
echo "=============================="
echo ""
echo "Before running this script, create an API token at:"
echo "https://dash.cloudflare.com/profile/api-tokens"
echo ""
echo "Token permissions required:"
echo "- Zone:DNS:Edit"
echo "- Zone:Zone:Read"
echo "- Include zones: tahmidul612.com"
echo ""
read -p "Enter your Cloudflare API Token: " CLOUDFLARE_TOKEN

if [ -z "$CLOUDFLARE_TOKEN" ]; then
    echo "Error: API token is required"
    exit 1
fi

echo ""
echo "Testing API token and fetching zone information..."

# Test the API token and get zone info
RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/client/v4/zones?name=tahmidul612.com" \
     -H "Authorization: Bearer $CLOUDFLARE_TOKEN" \
     -H "Content-Type: application/json")

SUCCESS=$(echo $RESPONSE | jq -r '.success')

if [ "$SUCCESS" != "true" ]; then
    echo "Error: Failed to authenticate with Cloudflare API"
    echo "Response: $RESPONSE"
    exit 1
fi

ZONE_ID=$(echo $RESPONSE | jq -r '.result[0].id')
ZONE_NAME=$(echo $RESPONSE | jq -r '.result[0].name')

echo ""
echo "✅ API Token is valid!"
echo ""
echo "Zone Information:"
echo "- Zone Name: $ZONE_NAME"
echo "- Zone ID: $ZONE_ID"
echo ""
echo "To configure DNS-01 challenges, run:"
echo ""
echo "ansible-playbook setup-dns01-cloudflare.yml -i inventory/hosts.yml \\"
echo "  -e cloudflare_api_token='$CLOUDFLARE_TOKEN'"
echo ""
echo "Save this token securely - you'll need it for the playbook!"