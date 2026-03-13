FROM alpine:3.21

RUN apk add --no-cache \
    openssh-server \
    fail2ban \
    rsyslog \
    logrotate \
    iptables \
    ip6tables \
    tzdata \
    wireguard-tools \
    && mkdir -p /var/run/fail2ban /var/log /etc/rsyslog.d

# Timezone
RUN cp /usr/share/zoneinfo/America/Los_Angeles /etc/localtime \
    && echo "America/Los_Angeles" > /etc/timezone

# Create user and unlock account for key-only auth
# passwd -d removes the password, which unlocks the account
# (passwd -u may refuse with "passwordless account" warning)
ARG SSH_USER=user
RUN adduser -D -s /bin/ash ${SSH_USER} \
    && passwd -d ${SSH_USER} \
    && mkdir -p /home/${SSH_USER}/.ssh \
    && chmod 700 /home/${SSH_USER}/.ssh \
    && chown -R ${SSH_USER}:${SSH_USER} /home/${SSH_USER}/.ssh

# SSH config
COPY sshd_config /etc/ssh/sshd_config

# fail2ban config
COPY jail.local /etc/fail2ban/jail.local
COPY sshd.local /etc/fail2ban/filter.d/sshd.local
COPY logrotate-auth /etc/logrotate.d/auth

# rsyslog config — route auth to dedicated log file
COPY rsyslog-auth.conf /etc/rsyslog.d/auth.conf

# Disable kernel log module (not available in containers)
RUN sed -i 's/module(load="imklog")/#module(load="imklog")/' /etc/rsyslog.conf

# bastion-stats script for monitoring
COPY bastion-stats /usr/local/bin/bastion-stats
RUN chmod +x /usr/local/bin/bastion-stats

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22222

ENTRYPOINT ["/entrypoint.sh"]
