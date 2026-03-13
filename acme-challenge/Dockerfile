FROM alpine:3.21

RUN apk add --no-cache \
    nginx \
    openssh-server \
    openssh-sftp-server

# Create acme user (no shell - SFTP only)
RUN adduser -D -s /sbin/nologin acme \
    && mkdir -p /home/acme/cert/.well-known/acme-challenge \
    && chown -R acme:acme /home/acme/cert

# SSH host keys directory
RUN mkdir -p /etc/ssh/keys

# NGINX config
COPY nginx.conf /etc/nginx/http.d/default.conf

# SSHD config for SFTP-only access
COPY sshd_config /etc/ssh/sshd_config.d/sftp.conf

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 80 2222

ENTRYPOINT ["/entrypoint.sh"]
