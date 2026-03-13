# Bastion host aliases — add to ~/.zshrc on the Docker host
# Docker container approach (replaces OrbStack machine aliases)
alias bastion-status="docker exec bastion fail2ban-client status sshd"
alias bastion-bans="docker exec bastion fail2ban-client get sshd banip --with-time"
alias bastion-log="docker logs -f bastion"
alias bastion-unban="docker exec bastion fail2ban-client set sshd unbanip"
alias bastion-stats="docker exec bastion bastion-stats"
alias bastion-shell="docker exec -it bastion /bin/ash"
