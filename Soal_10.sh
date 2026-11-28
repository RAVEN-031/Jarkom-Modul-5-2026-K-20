#!/bin/sh
# Soal 10 - Misato: remove the bogus SNAT planted by break_nat.sh.
#
# break_nat.sh installs:
#   iptables -t nat -A POSTROUTING -s 192.221.4.72/29 ! -d 192.221.0.0/16 \
#            -o eth1 -j SNAT --to-source 172.31.99.1
# Cage (192.221.4.72/29) traffic leaving Misato gets its source rewritten to
# 172.31.99.1, an address that exists nowhere, so replies never come back.
# Misato is a pure router: it must never translate anything.
#
# Idempotent: any POSTROUTING rule carrying the bogus --to-source is deleted,
# however its match options are ordered.
set -u

BOGUS=172.31.99.1

while iptables -t nat -S POSTROUTING 2>/dev/null | grep -v '^-P' | grep -q -- "--to-source $BOGUS"; do
    num=$(iptables -t nat -S POSTROUTING | grep -v '^-P' | grep -n -- "--to-source $BOGUS" | head -1 | cut -d: -f1)
    [ -n "$num" ] || break
    iptables -t nat -D POSTROUTING "$num" || break
done

echo "== Misato nat table =="
iptables -t nat -S
echo "== Misato routes =="
ip route
