# certbot-pi-duck 🦆🔒

---

This project automates the issuance and renewal of free Let's Encrypt **Wildcard** SSL certificates (e.g., `*.yourdomain.duckdns.org`) for domains managed via [DuckDNS](https://www.duckdns.org).

It uses Docker and the community image `infinityofspace/certbot_dns_duckdns` to perform the DNS-01 challenge (required for Wildcard certificates) without the need to expose your web server ports (like port 80). Furthermore, it automatically copies the newly generated certificates to your native NGINX directory and reloads the service, ensuring zero downtime.

### ⚠️ The DuckDNS Limitation

The DuckDNS API has a known limitation: it only allows **a single TXT record** at a time. Because of this, trying to generate a certificate that includes both the base domain (`yourdomain.duckdns.org`) and the wildcard (`*.yourdomain.duckdns.org`) in a single command causes Let's Encrypt validation to fail.
This script (`init-cert.sh`) circumvents this issue by elegantly performing the validation in two steps (first issuing the base, then expanding it to the wildcard), avoiding any validation errors.

### 🚀 How to Use

1. **Clone the repository:**

```shell
git clone https://github.com/your-user/certbot-pi-duck.git
cd certbot-pi-duck
```

2. **Configure your variables:**

Copy the example file and edit it with your data:

```shell
cp .env.example .env
nano .env
```

*(Fill in your DuckDNS token, email, domain, and your NGINX destination paths).*

3. **Generate the initial certificate:**

Run the initialization script. It will download the Docker image, perform the DNS challenge, and automatically deploy to NGINX.

```shell
chmod +x *.sh
./init-cert.sh
```

4. **Automate Renewals (Cron):**

Add the renewal script to the root user's cron (to have permission to reload NGINX):

```shell
sudo crontab -e
```

Add the following line to run every night:

```cron
30 1 * * * /absolute/path/to/certbot-pi-duck/renew-cert.sh >> /var/log/certbot-duckdns.log 2>&1
```

> [!TIP]
> Certbot is smart: by running every day, it won't make any requests to the Let's Encrypt API if the certificate has more than 30 days of validity left. It only renews when necessary.

## 📄 License

Copyright (c) 2026 Alex Mendes

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0.html)
