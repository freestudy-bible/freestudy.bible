#!/usr/bin/env bash
# Get free Let's Encrypt certificates for other names of the site and switch their nginx files on. Run ON the
# server with sudo:
#
#   ssh -t bible-and-beyond 'sudo ~/bible-and-beyond.com/deploy/get-letsencrypt-certificate.sh bible.orcas.church community.orcas.church'
#
# Each name needs an nginx file in deploy/nginx/<name>.conf and a place in LETSENCRYPT_SITES in
# install-system-config.sh, and its DNS must point at this server. The check is made over plain HTTP: the
# default server (bible-and-beyond.conf) serves /.well-known/acme-challenge/ from /var/www/letsencrypt.
# The certbot timer renews each certificate before it expires and reloads nginx afterwards (the deploy hook
# is kept in /etc/letsencrypt/renewal/<name>.conf). No email address is registered with Let's Encrypt.
# The Namecheap certificates of the other names are not touched.

set -euo pipefail

if [ "$(id -u)" != "0" ]; then
  echo "Run this with sudo." >&2
  exit 1
fi
if [ "$#" = 0 ]; then
  echo "Name the domains, for example: $0 bible.orcas.church" >&2
  exit 1
fi

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEBROOT=/var/www/letsencrypt

mkdir -p "$WEBROOT/.well-known/acme-challenge"
chmod -R 755 "$WEBROOT"

# The default server must already answer Let's Encrypt's checks.
"$REPO/deploy/install-system-config.sh"

for name in "$@"; do
  if [ ! -f "$REPO/deploy/nginx/$name.conf" ]; then
    echo "No deploy/nginx/$name.conf: add it first." >&2
    exit 1
  fi
  certbot certonly --webroot --webroot-path "$WEBROOT" \
    --cert-name "$name" --domain "$name" \
    --non-interactive --agree-tos --register-unsafely-without-email \
    --keep-until-expiring \
    --deploy-hook "systemctl reload nginx"
done

# Now that the certificates exist, switch the names' nginx files on.
"$REPO/deploy/install-system-config.sh"
