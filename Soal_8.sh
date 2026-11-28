#!/bin/sh
# Soal 8 - Tokyo3-Core: baseline service before it gets protected.
# Port 80 answers "Welcome to $(hostname)"; port 8080 answers "syifa imutz".
# Unserved ports must refuse immediately (no listener = RST), so nothing here
# touches port 22 or others.
#
# Idempotent: stale listeners for the served ports are killed and logs reset.
set -u

export DEBIAN_FRONTEND=noninteractive

# alpinet ships busybox nc; debinet needs netcat-traditional for `nc -l -p`
if command -v apt-get >/dev/null 2>&1 && ! dpkg -l netcat-traditional 2>/dev/null | grep -q '^ii'; then
    apt-get update -qq || echo "WARN: apt update failed"
    apt-get install -y -qq netcat-traditional || echo "WARN: netcat-traditional install failed"
fi

: > /root/tokyo3-80.log
pkill -f "nc -l -p 80" 2>/dev/null
nohup sh -c 'while true; do printf "Welcome to $(hostname)\n" | nc -l -p 80; done' >/dev/null 2>&1 &

: > /root/tokyo3-8080.log
pkill -f "nc -l -p 8080" 2>/dev/null
nohup sh -c 'while true; do printf "syifa imutz\n" | nc -l -p 8080; done' >/dev/null 2>&1 &

sleep 1
echo "== Tokyo3-Core listeners =="
ss -lnt 2>/dev/null | grep -E ':80\b|:8080\b' || echo "WARN: nothing listening"
