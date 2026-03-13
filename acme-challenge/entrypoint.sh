#!/bin/sh
set -e

# Set acme user password from environment
if [ -z "$ACME_PASSWORD" ]; then
    echo "ERROR: ACME_PASSWORD environment variable is required"
    exit 1
fi
echo "acme:${ACME_PASSWORD}" | chpasswd

# Chroot requires /home/acme to be root-owned
chown root:root /home/acme
chmod 755 /home/acme

# But the cert directory must be writable by acme for SFTP uploads
mkdir -p /home/acme/cert/.well-known/acme-challenge
chown -R acme:acme /home/acme/cert

# Generate host keys if not already present (persisted via volume)
if [ ! -f /etc/ssh/keys/ssh_host_ed25519_key ]; then
    ssh-keygen -t ed25519 -f /etc/ssh/keys/ssh_host_ed25519_key -N ""
    ssh-keygen -t rsa -b 4096 -f /etc/ssh/keys/ssh_host_rsa_key -N ""
    echo "Generated new SSH host keys"
fi

echo "Starting NGINX..."
nginx

echo "Starting SSHD on port 2222..."
exec /usr/sbin/sshd -D -e
