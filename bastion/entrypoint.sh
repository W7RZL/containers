#!/bin/sh
set -e

# Template sshd_config with listen address from environment
if [ -n "${LISTEN_ADDRESS}" ]; then
    sed -i "s/LISTEN_ADDRESS_PLACEHOLDER/${LISTEN_ADDRESS}/" /etc/ssh/sshd_config
fi

# Generate host keys if not already present (persisted via volume)
if [ ! -f /etc/ssh/host_keys/ssh_host_ed25519_key ]; then
    mkdir -p /etc/ssh/host_keys
    ssh-keygen -t ed25519 -f /etc/ssh/host_keys/ssh_host_ed25519_key -N ""
    ssh-keygen -t rsa -b 4096 -f /etc/ssh/host_keys/ssh_host_rsa_key -N ""
    echo "Generated new SSH host keys"
fi

# authorized_keys is bind-mounted read-only — permissions set on host side
# Just verify it exists
if [ ! -f /home/${SSH_USER:?}/.ssh/authorized_keys ]; then
    echo "WARNING: No authorized_keys found — SSH logins will fail"
fi


# Ensure log file exists for fail2ban
touch /var/log/auth.log

echo "Starting rsyslog..."
rsyslogd

echo "Starting wireguard..."
wg-quick up wg0

echo "Starting crond..."
/usr/sbin/crond

echo "Starting sshd on port 22222..."
/usr/sbin/sshd

# Small delay so rsyslog creates log entries before fail2ban reads them
sleep 2

echo "Starting fail2ban..."
rm -f /var/run/fail2ban/fail2ban.sock /var/run/fail2ban/fail2ban.pid
fail2ban-server -b

# Keep container running by tailing the auth log
# This also makes `docker logs bastion` show auth activity
exec tail -f /var/log/auth.log
