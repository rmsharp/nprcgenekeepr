#!/usr/bin/env bash
# The container's firewall (docs/planning/cleanroom-rewrite-plan.md section
# 4.3), run as root by entrypoint.sh before anything else. Every outgoing
# connection is refused except HTTPS to the hosts an interactive Claude Code
# session with a claude.ai login needs (code.claude.com/docs/en/network-config,
# read S1132) and DNS to the container's own resolver. It follows Claude Code's
# reference devcontainer init-firewall.sh, without its npm, GitHub and editor
# hosts, and tests itself before it returns. The addresses are looked up once,
# at start.
set -euo pipefail

allowed_hosts=(api.anthropic.com claude.ai platform.claude.com claude.com)

resolver=$(awk '/^nameserver/ { print $2; exit }' /etc/resolv.conf)
if [ -z "$resolver" ]; then
  echo "firewall: no resolver in /etc/resolv.conf" >&2
  exit 1
fi

ipset create allowed hash:ip -exist
ipset flush allowed
for host in "${allowed_hosts[@]}"; do
  addresses=$(getent ahostsv4 "$host" | awk '{ print $1 }' | sort -u)
  if [ -z "$addresses" ]; then
    echo "firewall: cannot look up $host" >&2
    exit 1
  fi
  for address in $addresses; do
    ipset add allowed "$address" -exist
  done
done

iptables -F
iptables -X
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT DROP
iptables -A INPUT -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -p udp -d "$resolver" --dport 53 -j ACCEPT
iptables -A OUTPUT -p tcp -d "$resolver" --dport 53 -j ACCEPT
iptables -A OUTPUT -p tcp --dport 443 -m set --match-set allowed dst -j ACCEPT
iptables -A OUTPUT -j REJECT --reject-with icmp-admin-prohibited

ip6tables -P INPUT DROP
ip6tables -P FORWARD DROP
ip6tables -P OUTPUT DROP
ip6tables -A INPUT -i lo -j ACCEPT
ip6tables -A OUTPUT -o lo -j ACCEPT

if curl -s --max-time 5 -o /dev/null https://example.com; then
  echo "firewall: https://example.com is reachable; not starting" >&2
  exit 1
fi
code=$(curl -s -o /dev/null --max-time 10 -w '%{http_code}' \
  https://api.anthropic.com/ || true)
if [ -z "$code" ] || [ "$code" = "000" ]; then
  echo "firewall: api.anthropic.com does not answer; not starting" >&2
  exit 1
fi
echo "firewall: on; outgoing HTTPS only to ${allowed_hosts[*]}" >&2
