#!/bin/bash
# init-cert.sh - Script for initial Wildcard certificate issuance

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
ENV_FILE="$DIR/.env"

if [ ! -f "$ENV_FILE" ]; then
    echo "Error: .env file not found in directory $DIR."
    exit 1
fi

source "$ENV_FILE"

# Mandatory variables validation
if [ -z "$DUCKDNS_TOKEN" ] || [ "$DUCKDNS_TOKEN" == "your_token_here" ]; then
    echo "Error: Please edit the $ENV_FILE file and add your DUCKDNS_TOKEN."
    exit 1
fi

if [ -z "$DOMAIN" ] || [ -z "$LETSENCRYPT_EMAIL" ] || [ -z "$NGINX_CERT_DEST" ] || [ -z "$NGINX_KEY_DEST" ]; then
    echo "Error: Please fill in all variables in the $ENV_FILE file (DOMAIN, LETSENCRYPT_EMAIL, NGINX_CERT_DEST, NGINX_KEY_DEST)."
    exit 1
fi

echo "Starting certificate issuance process for *.$DOMAIN via Docker..."
echo "This may take a few minutes due to DNS propagation time."

echo "DuckDNS has a limitation of only 1 TXT record at a time."
echo "To issue a certificate containing the base domain and wildcard together,"
echo "we need to perform the validation in two steps."

echo "---------------------------------------------------"
echo "Step 1/2: Validating the base domain ($DOMAIN)..."
docker run -it --rm --name certbot-base \
  -v "$DIR/letsencrypt/etc:/etc/letsencrypt" \
  -v "$DIR/letsencrypt/var:/var/lib/letsencrypt" \
  infinityofspace/certbot_dns_duckdns:latest \
  certonly \
  --non-interactive \
  --agree-tos \
  --email "$LETSENCRYPT_EMAIL" \
  --preferred-challenges dns \
  --authenticator dns-duckdns \
  --dns-duckdns-token "$DUCKDNS_TOKEN" \
  --dns-duckdns-propagation-seconds 60 \
  -d "$DOMAIN"

echo "---------------------------------------------------"
echo "Step 2/2: Expanding to include the Wildcard (*.$DOMAIN)..."
echo "Since the base domain is already validated, this step will only validate the Wildcard."
docker run -it --rm --name certbot-wildcard \
  -v "$DIR/letsencrypt/etc:/etc/letsencrypt" \
  -v "$DIR/letsencrypt/var:/var/lib/letsencrypt" \
  infinityofspace/certbot_dns_duckdns:latest \
  certonly \
  --expand \
  --non-interactive \
  --agree-tos \
  --email "$LETSENCRYPT_EMAIL" \
  --preferred-challenges dns \
  --authenticator dns-duckdns \
  --dns-duckdns-token "$DUCKDNS_TOKEN" \
  --dns-duckdns-propagation-seconds 60 \
  -d "$DOMAIN" -d "*.$DOMAIN"

# Check if certificates were generated successfully
CERT_PATH="$DIR/letsencrypt/etc/live/$DOMAIN/fullchain.pem"
KEY_PATH="$DIR/letsencrypt/etc/live/$DOMAIN/privkey.pem"

if sudo test -f "$CERT_PATH" && sudo test -f "$KEY_PATH"; then
    echo "Certificates generated successfully!"
    echo "Copying certificates to destination directories..."
    
    DEST_DIR=$(dirname "$NGINX_CERT_DEST")
    sudo mkdir -p "$DEST_DIR"
    
    sudo cp "$CERT_PATH" "$NGINX_CERT_DEST"
    sudo cp "$KEY_PATH" "$NGINX_KEY_DEST"
    
    echo "Reloading NGINX..."
    sudo systemctl reload nginx
    echo "Process completed successfully."
else
    echo "There was a problem during certificate generation. Check the logs above."
    exit 1
fi
