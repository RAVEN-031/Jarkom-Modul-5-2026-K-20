#!/bin/sh
# Soal 3 - Fuyutsuki: static routing, minimal route count.
# branch: default up + one route per child subnet
# No node addressing here (temporary test-node IPs are set manually per soal).
set -u

ip route replace default via 192.221.4.117

ip route replace 192.221.3.192/27 via 192.221.4.150
ip route replace 192.221.4.80/29 via 192.221.4.130

echo "== Fuyutsuki routes =="
ip route
