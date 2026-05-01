#!/bin/bash
# renew-cert.sh - Script for automated renewal via Cron

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
ENV_FILE="$DIR/.env"

if [ -f "$ENV_FILE" ]; then
    source "$ENV_FILE"
else
    echo "Error: .env file not found. Canceling renewal."
    exit 1
fi

if [ -z "$DOMAIN" ] || [ -z "$NGINX_CERT_DEST" ] || [ -z "$NGINX_KEY_DEST" ]; then
    echo "Error: Variables not set in .env. Canceling renewal."
    exit 1
fi

echo "[$(date)] Starting Let's Encrypt certificate renewal check for $DOMAIN..."

# Runs certbot renew silently
docker run --rm --name certbot-renew \
  -v "$DIR/letsencrypt/etc:/etc/letsencrypt" \
  -v "$DIR/letsencrypt/var:/var/lib/letsencrypt" \
  infinityofspace/certbot_dns_duckdns:latest \
  renew --quiet

CERT_PATH="$DIR/letsencrypt/etc/live/$DOMAIN/fullchain.pem"
KEY_PATH="$DIR/letsencrypt/etc/live/$DOMAIN/privkey.pem"

# Copies files and reloads NGINX
if sudo test -f "$CERT_PATH" && sudo test -f "$KEY_PATH"; then
    sudo cp "$CERT_PATH" "$NGINX_CERT_DEST"
    sudo cp "$KEY_PATH" "$NGINX_KEY_DEST"
    
    sudo systemctl reload nginx
    echo "[$(date)] Check complete. Files copied and NGINX reloaded."
else
    echo "[$(date)] Error: Certificates not found in $CERT_PATH"
    exit 1
fi
