#!/bin/sh
# Soal 7 - Magi-Balthasar: activate the MAGI listener(s) on Switch-Terminal.
# Installs iptables and netcat-traditional (soal requirement), then keeps the
# port(s) 5000, 5001 served. Every received message is appended to a log so it can
# be shown as proof.
#
# Idempotent: old listeners for these ports are killed and the logs truncated,
# so re-running never stacks duplicate listeners.
set -u

export DEBIAN_FRONTEND=noninteractive

if ! command -v iptables >/dev/null 2>&1; then
    apt-get update -qq || echo "WARN: apt update failed"
    apt-get install -y -qq iptables || echo "WARN: iptables install failed"
fi

# classic syntax `nc -l -p <port>` comes from netcat-traditional
if ! dpkg -l netcat-traditional 2>/dev/null | grep -q '^ii'; then
    apt-get update -qq || echo "WARN: apt update failed"
    apt-get install -y -qq netcat-traditional || echo "WARN: netcat-traditional install failed"
fi

: > /root/balthasar-5000.log
pkill -f "nc -l -p 5000" 2>/dev/null
nohup sh -c 'while true; do nc -l -p 5000 >> /root/balthasar-5000.log 2>/dev/null; done' >/dev/null 2>&1 &

: > /root/balthasar-5001.log
pkill -f "nc -l -p 5001" 2>/dev/null
nohup sh -c 'while true; do nc -l -p 5001 >> /root/balthasar-5001.log 2>/dev/null; done' >/dev/null 2>&1 &

sleep 1
echo "== Magi-Balthasar listeners =="
ss -lnt 2>/dev/null | grep -E ':5000\b|:5001\b' || netstat -lnt 2>/dev/null | grep -E ':5000\b|:5001\b' || echo "WARN: nothing listening"
