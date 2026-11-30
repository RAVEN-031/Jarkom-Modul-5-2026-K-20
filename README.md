# Laporan Praktikum Modul 5 — Operation Geofront

**Kelompok K-20** · Komunikasi Data & Jaringan Komputer 2026

| Item | Nilai |
|---|---|
| Controller | GNS3 3.0.6 — `http://10.4.89.246` |
| Project | `K-20-MODUL-5` |
| Prefix kelompok | `192.221.0.0/21` |
| Image | `ardhptr21/debinet:latest` (router, MAGI, Tokyo3-Core) · `ardhptr21/alpinet:latest` (host) |
| Sumber alamat | Google Sheet "Subnetting Modul 5" (tab `VLSM`) |

**Pembagian kerja:** Soal 1–10 oleh satu anggota, Soal 11–19 oleh anggota lainnya.

**Alur deploy:** seluruh konfigurasi node ditulis sebagai shell script di `/root/<NN>-<Node>.sh` (persisten),
dan `/root/init.sh` menjalankan setiap `/root/[0-9]*.sh` secara berurutan saat node boot. Konfigurasi
interface/IP non-router ditulis langsung ke `/etc/network/interfaces` melalui GNS3 (setara menu
*Edit network configuration*), tanpa script di dalam node.

---

## Soal 1 — Markas Tanpa Peta (VLSM)

### Tujuan Soal
Membagi prefix kelompok `192.221.0.0/21` dengan VLSM untuk **17 LAN** dan **16 link antar-router**,
urut dari kebutuhan terbesar. Tabel harus memuat network, prefix, gateway, broadcast, IP terpakai, dan
sisa; disertai gambar pohon IP.

### Aturan yang Dipakai
- **Gateway = IP usable pertama** subnet (glosarium).
- **Node di switch** menerima IP usable berikutnya sesuai urutan penulisan nama pada gambar.
- **Sisa IP = usable − (jumlah host + 1 gateway)** — gateway memakai satu alamat usable.
- **Urutan VLSM:** kebutuhan terbesar dulu; bila ukuran sama, LAN didahulukan daripada link, lalu urutan tabel.
- **Tie-break** menghasilkan urutan `/29`: Lab, Radar, Terminal, Cage, Dogma, Monolith.

### Hasil Pembagian (ringkasan)

| No | Subnet | Network | Prefix | Gateway | Broadcast | Sisa |
|---|---|---|---|---|---|---|
| 1 | Quarters | 192.221.0.0 | /23 | 192.221.0.1 | 192.221.1.255 | 9 |
| 2 | Comm | 192.221.2.0 | /24 | 192.221.2.1 | 192.221.2.255 | 53 |
| 3 | Hangar | 192.221.3.0 | /25 | 192.221.3.1 | 192.221.3.127 | 25 |
| 4 | Bunker | 192.221.3.128 | /26 | 192.221.3.129 | 192.221.3.191 | 6 |
| 5 | Medic | 192.221.3.192 | /27 | 192.221.3.193 | 192.221.3.223 | 3 |
| 6 | Relay | 192.221.3.224 | /27 | 192.221.3.225 | 192.221.3.255 | 4 |
| 7 | Garden | 192.221.4.0 | /27 | 192.221.4.1 | 192.221.4.31 | 15 |
| 8 | Dock | 192.221.4.32 | /28 | 192.221.4.33 | 192.221.4.47 | 1 |
| 9 | Lab | 192.221.4.48 | /29 | 192.221.4.49 | 192.221.4.55 | 0 |
| 10 | Radar | 192.221.4.56 | /29 | 192.221.4.57 | 192.221.4.63 | 1 |
| 11 | Terminal | 192.221.4.64 | /29 | 192.221.4.65 | 192.221.4.71 | 2 |
| 12 | Cage | 192.221.4.72 | /29 | 192.221.4.73 | 192.221.4.79 | 2 |
| 13 | Dogma | 192.221.4.80 | /29 | 192.221.4.81 | 192.221.4.87 | 3 |
| 14 | Monolith | 192.221.4.88 | /29 | 192.221.4.89 | 192.221.4.95 | 3 |
| 15 | Archive | 192.221.4.96 | /30 | 192.221.4.97 | 192.221.4.99 | 0 |
| 16 | Intel | 192.221.4.100 | /30 | 192.221.4.101 | 192.221.4.103 | 0 |
| 17 | Cmd | 192.221.4.104 | /30 | 192.221.4.105 | 192.221.4.107 | 0 |

16 link router-router memakai `/30` berurutan `192.221.4.108/30` … `192.221.4.168/30`
(Gendo-Yui, Yui-Shinji, Gendo-Fuyutsuki, Gendo-Shigeru, Gendo-Misato, Fuyutsuki-Toji, Gendo-Kaji,
Gendo-Asuka, Yui-Mari, Yui-Rei, Fuyutsuki-Maya, Shigeru-Makoto, Asuka-Kensuke, Asuka-Ritsuko,
Gendo-Hikari, Hikari-Kaworu). Alokasi berakhir di `192.221.4.171`, masih di dalam `/21`.

### Perhitungan Satu Subnet (contoh: Quarters, 500 host)
```
Kebutuhan = 500 host + 1 gateway = 501 alamat usable
/23 → 2^(32-23) = 512 alamat total → 512 − 2 = 510 usable
510 ≥ 501  ✓  (prefix terkecil yang muat)
Network   : 192.221.0.0
Gateway   : 192.221.0.1      (usable pertama)
Broadcast : 192.221.1.255
Rentang   : 192.221.0.2 – 192.221.1.254
Sisa      : 510 − 501 = 9
```

### Catatan Garden
Garden butuh 14 host. `/28` hanya menyediakan **14 usable**, sedangkan kebutuhan menjadi
**14 + 1 gateway = 15**. Karena itu Garden memakai **`/27`** (30 usable, sisa 15), dan seluruh subnet
setelahnya bergeser 16 alamat. Ini adalah satu-satunya baris yang prefixnya berubah akibat aturan gateway.

### Catatan CIDR
Urutan "kebutuhan terbesar dulu" membuat subnet tiap cabang tersebar, sehingga **tidak ada cabang yang
tepat membentuk satu CIDR**. Penggabungan yang valid secara aritmetika (mis. Hangar+Bunker+Medic+Relay
→ `192.221.3.0/24`) justru mencampur subnet dari cabang berbeda, sehingga tidak boleh diiklankan sebagai
satu rute. Karena klausa peringkasan pada soal 3 bersifat kondisional ("jika bisa digabung tepat"),
soal 3 diselesaikan dengan rute per-subnet.

---

## Soal 2 — Geofront Gelap Gulita (Alamat Router + IP Forwarding)

### Tujuan Soal
Memberi IP pada **setiap interface router** sesuai soal 1, mengaktifkan IP forwarding di semua router,
dan hanya **Gendo** yang memperoleh alamat dari NAT1 melalui DHCP.

### Script
Satu script per router: `scripts/02-addressing/<Node>.sh` → `/root/02-<Node>.sh`.
Script menulis `/etc/network/interfaces` (persisten) lalu menerapkannya langsung dengan `ip`.
Contoh representatif: **`Soal_2.sh`** (Fuyutsuki).

```sh
cat > /etc/network/interfaces <<'EOC'
auto lo
iface lo inet loopback

# LAN Switch-Terminal
auto eth0
iface eth0 inet static
    address 192.221.4.65/29
# to Gendo
auto eth1
iface eth1 inet static
    address 192.221.4.118/30
# to Maya
auto eth2
iface eth2 inet static
    address 192.221.4.149/30
# to Toji
auto eth3
iface eth3 inet static
    address 192.221.4.129/30
EOC

ip link set lo up
ip addr flush dev eth0 2>/dev/null
ip addr add 192.221.4.65/29 dev eth0
ip link set eth0 up
# ... (eth1..eth3 sama polanya)

echo 1 > /proc/sys/net/ipv4/ip_forward 2>/dev/null || sysctl -w net.ipv4.ip_forward=1 >/dev/null
grep -q '^net.ipv4.ip_forward' /etc/sysctl.conf 2>/dev/null || echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf
```

### Peta Interface (dari kabel topologi)

| Router | eth0 (LAN) | Interface link |
|---|---|---|
| Gendo | Cmd `.4.105/30` | eth1 **DHCP (NAT1)**, eth2 Yui `.4.109`, eth3 Hikari `.4.165`, eth4 Fuyutsuki `.4.117`, eth5 Shigeru `.4.121`, eth6 Misato `.4.125`, eth8 Kaji `.4.133`, eth9 Asuka `.4.137` |
| Yui | Hangar `.3.1/25` | Gendo `.4.110`, Mari `.4.141`, Rei `.4.145`, Shinji `.4.113` |
| Fuyutsuki | Terminal `.4.65/29` | Gendo `.4.118`, Maya `.4.149`, Toji `.4.129` |
| Asuka | Archive `.4.97/30` | Gendo `.4.138`, Kensuke `.4.157`, Ritsuko `.4.161` |
| Shigeru | Monolith `.4.89/29` | Gendo `.4.122`, Makoto `.4.153` |
| Hikari | Comm `.2.1/24` | Gendo `.4.166`, Kaworu `.4.169` |
| lainnya | 1 LAN | 1–2 link sesuai topologi |

### Cara Uji
```sh
# di setiap router
ip -br a
cat /proc/sys/net/ipv4/ip_forward      # harus 1

# ping dua ujung tiap link router-router, contoh:
#   Gendo 192.221.4.109  <->  Yui 192.221.4.110
#   Gendo 192.221.4.117  <->  Fuyutsuki 192.221.4.118
```

### Hasil
`ip -br a` pada Gendo menampilkan 8 alamat statis + lease DHCP `192.168.122.159/24` pada eth1;
`ip_forward` bernilai `1` di seluruh 17 router. Ping dua ujung link berhasil 0% loss.

---

## Soal 3 — Pulau-pulau yang Terpisah (Routing Statis)

### Tujuan Soal
Menghubungkan seluruh subnet dengan routing statis, **jumlah rute sesedikit mungkin**:
router selain Gendo cukup satu default route ke atas + rute ke subnet di bawahnya; Gendo memakai
default route ke NAT1.

### Desain Rute
- **Gendo:** `default` via NAT1 (dibaca langsung dari lease DHCP) + **16 rute LAN**, masing-masing
  melalui neighbor yang **benar-benar terhubung langsung**.
- **Router cabang** (Yui, Fuyutsuki, Shigeru, Asuka, Hikari): default ke atas + satu rute per LAN anak.
- **Router daun** (Mari, Rei, Shinji, Maya, Toji, Makoto, Misato, Kaji, Kaworu, Kensuke, Ritsuko):
  hanya satu default route.
- Link transit `/30` tidak dirutekan karena kedua ujungnya terhubung langsung (connected route
  dibuat kernel otomatis).

### Script
`scripts/03-routing/<Node>.sh` → `/root/03-<Node>.sh`, representatif **`Soal_3.sh`** (Fuyutsuki):

```sh
ip route replace default via 192.221.4.117          # ke Gendo
ip route replace 192.221.3.192/27 via 192.221.4.150 # Medic (LAN Maya)
ip route replace 192.221.4.80/29  via 192.221.4.130 # Dogma (LAN Toji)
```

Gendo (ringkas):
```sh
GW=$(ip -4 route show dev eth1 | awk '/default/ {print $3; exit}')
[ -n "$GW" ] && ip route replace default via "$GW"

ip route replace 192.221.0.0/23   via 192.221.4.110   # Quarters (via Yui)
ip route replace 192.221.3.0/25   via 192.221.4.110   # Hangar
ip route replace 192.221.4.32/28  via 192.221.4.110   # Dock
ip route replace 192.221.4.0/27   via 192.221.4.110   # Garden (Shinji di bawah Yui)
ip route replace 192.221.3.192/27 via 192.221.4.118   # Medic (via Fuyutsuki)
ip route replace 192.221.4.64/29  via 192.221.4.118   # Terminal
ip route replace 192.221.4.80/29  via 192.221.4.118   # Dogma (via Fuyutsuki)
ip route replace 192.221.4.88/29  via 192.221.4.122   # Monolith (via Shigeru)
ip route replace 192.221.4.56/29  via 192.221.4.122   # Radar (via Shigeru)
ip route replace 192.221.4.72/29  via 192.221.4.126   # Cage (via Misato)
ip route replace 192.221.4.100/30 via 192.221.4.134   # Intel (via Kaji)
ip route replace 192.221.4.96/30  via 192.221.4.138   # Archive (via Asuka)
ip route replace 192.221.4.48/29  via 192.221.4.138   # Lab (via Asuka)
ip route replace 192.221.3.128/26 via 192.221.4.138   # Bunker (via Asuka)
ip route replace 192.221.2.0/24   via 192.221.4.166   # Comm (via Hikari)
ip route replace 192.221.3.224/27 via 192.221.4.166   # Relay (via Hikari)
```

### Catatan "Nexthop has invalid gateway"
Kernel menolak `ip route ... via <X>` bila X tidak reachable lewat subnet yang terhubung langsung.
Kesalahan awal (rute LAN anak ditunjuk langsung ke router cucu, mis. Dogma via `.4.130` milik Toji)
menghasilkan 6 rute gagal. Perbaikan: setiap rute memakai neighbor langsung (Dogma via Fuyutsuki
`.4.118`, Radar via Shigeru `.4.122`, Bunker/Lab via Asuka `.4.138`, Relay via Hikari `.4.166`,
Garden via Yui `.4.110`). Setelah perbaikan: **0 error**, 16 rute terpasang.

### Cara Uji
```sh
ip route                                   # Gendo: 16 "via" + default
ip route get 192.221.3.130                 # -> via 192.221.4.138 dev eth9
# dari Armisael (192.221.4.91):
ping -c 3 192.221.4.82     # Lilith
ping -c 3 192.221.3.130    # Sachiel
ping -c 3 192.221.2.2      # Comm-Net
```

---

## Soal 4 — Haus Kabar dari Dunia Luar (NAT + DNS)

### Tujuan Soal
Memberi seluruh jaringan akses internet lewat Gendo, **tanpa perlu mengubah konfigurasi saat IP NAT1
berganti**; hanya trafik dari prefix internal yang keluar lewat NAT1 yang diterjemahkan, sedangkan
trafik antar-LAN tetap membawa alamat asli pengirim.

### Script — `Soal_4.sh` (`/root/04-Gendo.sh`)
```sh
IIF=eth1
PFX=192.221.0.0/21

iptables -t nat -C POSTROUTING -o "$IIF" -s "$PFX" -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -o "$IIF" -s "$PFX" -j MASQUERADE
```

### Alasan Desain
| Kebutuhan soal | Cara dipenuhi |
|---|---|
| Tidak berubah saat IP NAT1 berganti | Rule **tidak memuat alamat**: match pada interface `-o eth1`, aksi `MASQUERADE` mengikuti IP eth1 saat itu |
| Hanya trafik internal yang keluar lewat NAT1 | `-s 192.221.0.0/21` |
| Antar-LAN tetap alamat asli | trafik antar-LAN keluar lewat interface lain, sehingga tidak match `-o eth1` |
| Idempoten | `-C` sebelum `-A`; aman dijalankan ulang oleh `init.sh` |

### DNS
`/etc/resolv.conf` node diisi `nameserver 8.8.8.8`. Catatan: pada lab ini `192.168.122.1`
(gateway NAT1) **tidak menjawab UDP/53**, sehingga resolver harus diarahkan ke `8.8.8.8`.
Pada soal 6 pengisian resolver ini dipasang sebagai hook `up` di `/etc/network/interfaces`
sehingga bertahan setelah restart.

### Cara Uji
```sh
# di Gendo
iptables -t nat -L POSTROUTING -nv       # 1 rule MASQUERADE + counter bertambah

# dari Armisael dan Lilith
ping -c 3 8.8.8.8
ping -c 3 deb.debian.org
```

### Hasil
Kedua host berhasil `ping 8.8.8.8` dan `ping deb.debian.org` (0% loss). Counter rule MASQUERADE
bertambah setiap ada trafik keluar.

---

## Soal 5 — Pintu Depan Dikunci Rapat (Firewall Gendo)

### Tujuan Soal
Policy `INPUT` dan `FORWARD` menjadi `DROP`, lalu izinkan: (a) balasan koneksi yang sudah ada,
(b) trafik internal ke internet, (c) trafik antar-LAN, (d) trafik internal ke Gendo sendiri.
Loopback dan DHCP dari NAT1 harus tetap jalan. Soal 2–4 harus tetap berfungsi.

### Script — `Soal_5.sh` (`/root/05-Gendo.sh`)
```sh
PFX=192.221.0.0/21
UPLINK=eth1

iptables -F INPUT; iptables -F FORWARD; iptables -F OUTPUT

iptables -A INPUT -i lo -j ACCEPT                                          # loopback
iptables -A INPUT   -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT   # (a)
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT   # (a)
iptables -A INPUT -i "$UPLINK" -p udp --sport 67 --dport 68 -j ACCEPT      # DHCP NAT1
iptables -A INPUT -s "$PFX" -j ACCEPT                                      # (d)
iptables -A FORWARD -s "$PFX" -d "$PFX" -j ACCEPT                          # (c)
iptables -A FORWARD -s "$PFX" -o "$UPLINK" -j ACCEPT                       # (b)

iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT
```

### Alasan Desain
- Urutan wajib: seluruh rule `ACCEPT` dipasang **sebelum** policy diubah ke `DROP`.
- `OUTPUT` tetap `ACCEPT` agar router boleh memulai koneksi.
- Rule DHCP (`udp 67→68` di eth1) wajib ada; tanpanya lease berakhir ≤1 jam dan eth1 mati.
- `iptables -F` di awal membuat script idempoten: jumlah baris `iptables -S` selalu 7 rule
  (ini juga yang diuji soal 18).

### Cara Uji
```sh
# di Gendo
iptables -S
# -P INPUT DROP, -P FORWARD DROP, -P OUTPUT ACCEPT, 7 rule -A

# soal 2-4 harus tetap jalan
ip -br a show eth1                 # lease DHCP masih ada
# dari Armisael
ping -c 3 8.8.8.8
ping -c 3 192.221.3.130            # antar-LAN
```

---

## Soal 6 — Alamat Para Pilot (IP Permanen Non-Router)

### Tujuan Soal
Memberi IP statis dan gateway ke **semua node non-router** sesuai aturan alamat glosarium,
disimpan agar bertahan setelah restart.

### Cara Pengerjaan
Konfigurasi ditulis ke **`/etc/network/interfaces`** pada tiap container melalui **GNS3 files API** —
file yang sama dengan yang diedit menu *Edit network configuration* di GUI. Tidak ada script di dalam
node non-router, sehingga tampilan konfigurasi identik dengan pengaturan lewat GNS3.

Contoh isi (Unit-01):
```
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet static
    address 192.221.4.74
    netmask 255.255.255.248
    gateway 192.221.4.73
    up echo 'nameserver 8.8.8.8' > /etc/resolv.conf
```

Hook `up` menulis resolver setiap interface dinyalakan, sehingga DNS bertahan setelah restart.

### Tabel Alamat Seluruh Node Non-Router

| Node | IP | Gateway | Node | IP | Gateway |
|---|---|---|---|---|---|
| Quarters | 192.221.0.2/23 | .0.1 | Magi-Casper | 192.221.4.66/29 | .4.65 |
| Comm-Net | 192.221.2.2/24 | .2.1 | Magi-Balthasar | 192.221.4.67/29 | .4.65 |
| Hangar-Crew | 192.221.3.2/25 | .3.1 | Magi-Melchior | 192.221.4.68/29 | .4.65 |
| Sachiel | 192.221.3.130/26 | .3.129 | Unit-01 | 192.221.4.74/29 | .4.73 |
| Pen-Pen | 192.221.3.194/27 | .3.193 | Unit-02 | 192.221.4.75/29 | .4.73 |
| Medic-Bay | 192.221.3.195/27 | .3.193 | Unit-00 | 192.221.4.76/29 | .4.73 |
| Relay-Node | 192.221.3.226/27 | .3.225 | Lilith | 192.221.4.82/29 | .4.81 |
| Garden-Staff | 192.221.4.2/27 | .4.1 | Adam | 192.221.4.83/29 | .4.81 |
| Dock-Crew | 192.221.4.34/28 | .4.33 | Zeruel | 192.221.4.90/29 | .4.89 |
| Entry-Plug | 192.221.4.50/29 | .4.49 | Armisael | 192.221.4.91/29 | .4.89 |
| Dummy-Plug | 192.221.4.51/29 | .4.49 | Radar-Array | 192.221.4.58/29 | .4.57 |
| Archive-Vault | 192.221.4.98/30 | .4.97 | Spy | 192.221.4.102/30 | .4.101 |
| Tokyo3-Core | 192.221.4.106/30 | .4.105 | | | |

### Cara Uji
```sh
# di Unit-01
ip -br a                    # eth0 192.221.4.74/29
ping -c 3 192.221.4.73      # gateway, 0% loss

# restart container lalu ulangi: alamat kembali otomatis dari /etc/network/interfaces
```

---

## Soal 7 — Membangunkan MAGI (Listener)

### Tujuan Soal
Mengaktifkan Casper, Balthasar, dan Melchior sebagai peladen: pasang `iptables` dan
`netcat-traditional` lewat `/root/<nama>.sh`, lalu nyalakan listener sesuai port glosarium
(Casper 5000, Balthasar 5000 & 5001, Melchior 5000). Kirim pesan dari Lilith ke ketiganya.

### Script — `Soal_7.sh` (`/root/magi-balthasar.sh` sebagai contoh; Casper/Melchior sama dengan satu port)
```sh
export DEBIAN_FRONTEND=noninteractive

if ! command -v iptables >/dev/null 2>&1; then
    apt-get update -qq || echo "WARN: apt update failed"
    apt-get install -y -qq iptables || echo "WARN: iptables install failed"
fi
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
```

### Cara Uji
```sh
# cek listener
ss -lnt | grep -E ':5000|:5001'

# dari Lilith (192.221.4.82)
echo "halo casper"    | nc -w2 192.221.4.66 5000
echo "halo balthasar" | nc -w2 192.221.4.67 5000
echo "halo balthasar 5001" | nc -w2 192.221.4.67 5001
echo "halo melchior"  | nc -w2 192.221.4.68 5000

# pesan diterima (catatan: listener versi soal 11 menyimpan ke /tmp)
cat /root/balthasar-5000.log
cat /root/balthasar-5001.log
```

### Hasil
Keempat pengiriman diterima; isi log membuktikan pesan sampai ke masing-masing MAGI.

---

## Soal 8 — Mengenali Kondisi Normal (Layanan Dasar)

### Tujuan Soal
Pen-Pen dan Tokyo3-Core harus melayani lebih dulu sebelum dilindungi: port 80 menjawab
`Welcome to {hostname}`, port 8080 di Tokyo3-Core menjawab `syifa imutz`. Port yang tidak dilayani
harus **langsung gagal**, bukan menggantung.

### Script — `Soal_8.sh` (`/root/tokyo3-core.sh`)
```sh
# alpinet memakai nc busybox; debinet memakai netcat-traditional untuk `nc -l -p`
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
```

### Cara Uji
```sh
# dari Lilith
echo test | nc -w2 192.221.3.194 80     # Welcome to Pen-Pen
echo test | nc -w2 192.221.4.106 80     # Welcome to Tokyo3-Core
echo test | nc -w2 192.221.4.106 8080   # syifa imutz

# port tidak dilayani harus langsung gagal (rc=1), bukan menggantung
nc -w2 192.221.4.106 22; echo "exit=$?"
```

### Hasil
| Target | Keluaran | Exit |
|---|---|---|
| Pen-Pen:80 | `Welcome to Pen-Pen` | 0 |
| Tokyo3-Core:80 | `Welcome to Tokyo3-Core` | 0 |
| Tokyo3-Core:8080 | `syifa imutz` | 0 |
| Tokyo3-Core:22 | *(kosong)* | **1 (seketika)** |

---

## Soal 9 — Jalur Belakang Diutak-atik (Repair `break_routing.sh`)

### Tujuan Soal
Menjalankan `break_routing.sh` di Shigeru, menemukan **semua** penyebab, memperbaiki, lalu
membuktikan Lilith bisa ping Armisael kembali.

### Gejala
```
Lilith -> Armisael (192.221.4.91) : 100% packet loss
Armisael -> gateway (192.221.4.89) : berhasil
```

### Penyebab — script menanam **empat** kerusakan
| # | Kerusakan | Akibat |
|---|---|---|
| 1 | `echo 0 > /proc/sys/net/ipv4/ip_forward` | Shigeru tidak meneruskan paket |
| 2 | `ip route replace default via 192.221.4.154 dev eth2` | default diarahkan ke **Makoto**, bukan Gendo (`.4.121`) |
| 3 | `ip route add blackhole 192.221.4.72/29` | LAN Cage dibuang |
| 4 | `ip rule add iif eth0 lookup 100` + table 100 `unreachable default` | paket **dari** LAN Monolith dibuang sebelum tabel main dibaca |

**Mengapa gejalanya begitu:** ping Armisael→`.89` adalah pengiriman lokal (tidak melewati aturan policy),
sehingga berhasil. Semua paket yang harus **diteruskan** keluar LAN mati di aturan policy nomor 90.

### Script Perbaikan — `Soal_9.sh` (`/root/09-Shigeru.sh`)
```sh
echo 1 > /proc/sys/net/ipv4/ip_forward 2>/dev/null || sysctl -w net.ipv4.ip_forward=1 >/dev/null

ip rule del iif eth0 lookup 100 priority 90 2>/dev/null
ip rule del iif eth0 lookup 100 2>/dev/null
ip route flush table 100 2>/dev/null

ip route del blackhole 192.221.4.72/29 2>/dev/null

ip route replace default via 192.221.4.121 dev eth1

[ -f /root/03-Shigeru.sh ] && /bin/sh /root/03-Shigeru.sh
```

### Cara Uji
```sh
# sebelum: gagal
# sesudah:
ping -c 3 192.221.4.91        # dari Lilith -> 0% loss
ip rule show                  # rule 90 hilang
ip route                      # default via 192.221.4.121
cat /proc/sys/net/ipv4/ip_forward   # 1
```

---

## Soal 10 — Para Pilot Terkunci di Dalam (Repair `break_nat.sh`)

### Tujuan Soal
Menjalankan `break_nat.sh` di **Misato dan Gendo** (file sama), menjelaskan mengapa Cage terdampak
tetapi Intel tidak, memperbaiki, lalu membuktikan Unit-01 bisa ping 8.8.8.8 dan menyebut router mana
yang menterjemahkan alamat sumber.

### Gejala
```
Unit-01 (Cage)  -> 8.8.8.8 : gagal
Spy     (Intel) -> 8.8.8.8 : berhasil
Cage -> Lilith             : berhasil (antar-LAN)
```

### Penyebab — dua kerusakan dari file yang sama
**Di Misato:**
```
-A POSTROUTING -s 192.221.4.72/29 ! -d 192.221.0.0/16 -o eth1 -j SNAT --to-source 172.31.99.1
```
Trafik Cage yang keluar Misato diubah alamat sumbernya menjadi `172.31.99.1` (alamat yang tidak ada),
sehingga balasan tidak pernah kembali.

**Di Gendo:**
```
-A POSTROUTING -s 192.221.4.64/29 -o eth1 -j RETURN
```
`RETURN` dipasang **sebelum** MASQUERADE → trafik LAN Terminal (MAGI) tidak diterjemahkan.

### Mengapa Cage terdampak tetapi Intel tidak
```
Unit-01 (Cage)  → Misato → Gendo → NAT1 → internet    ← melewati Misato
Spy     (Intel) → Kaji   → Gendo → NAT1 → internet    ← tidak melewati Misato
```
Hanya jalur Cage yang melewati Misato, sehingga hanya Cage yang alamat sumbernya dirusak.
Ping Cage→Lilith tetap berhasil karena trafik antar-LAN tidak match `! -d 192.221.0.0/16`.

### Router yang menterjemahkan alamat sumber
**Gendo**, melalui `MASQUERADE -o eth1 -s 192.221.0.0/21`. Misato adalah router murni dan tidak boleh
melakukan translasi apa pun.

### Script Perbaikan — `Soal_10.sh`
`/root/10-Misato.sh`:
```sh
BOGUS=172.31.99.1
while iptables -t nat -S POSTROUTING 2>/dev/null | grep -v '^-P' | grep -q -- "--to-source $BOGUS"; do
    num=$(iptables -t nat -S POSTROUTING | grep -v '^-P' | grep -n -- "--to-source $BOGUS" | head -1 | cut -d: -f1)
    [ -n "$num" ] || break
    iptables -t nat -D POSTROUTING "$num" || break
done
```
Catatan: `iptables -C` tidak bisa dipakai karena rule tersimpan dengan klausa `! -d 192.221.0.0/16`,
sehingga penghapusan dilakukan **berdasarkan nomor rule**.

`/root/10-Gendo.sh`:
```sh
while iptables -t nat -C POSTROUTING -s 192.221.4.64/29 -o eth1 -j RETURN 2>/dev/null; do
    iptables -t nat -D POSTROUTING -s 192.221.4.64/29 -o eth1 -j RETURN
done
while iptables -t nat -C POSTROUTING -o eth1 -j RETURN 2>/dev/null; do
    iptables -t nat -D POSTROUTING -o eth1 -j RETURN
done

[ -f /root/04-Gendo.sh ] && /bin/sh /root/04-Gendo.sh
```

### Cara Uji
```sh
# sebelum perbaikan
ping -c 3 8.8.8.8        # di Unit-01: gagal
# sesudah perbaikan
ping -c 3 8.8.8.8        # di Unit-01: berhasil
ping -c 3 8.8.8.8        # di Spy: berhasil (memang tidak pernah rusak)

iptables -t nat -S POSTROUTING   # Misato: kosong
iptables -t nat -L POSTROUTING -nv   # Gendo: 1 MASQUERADE + counter
```

---

## Soal 11 — Casper Harus Jadi Hantu

### Tujuan Soal
Menyembunyikan **`Magi-Casper`** (`192.221.4.66`) agar tidak ada perangkat lain yang bisa mem-ping Casper, **termasuk perangkat satu switch** (`Magi-Balthasar` & `Magi-Melchior`). Rule harus dipasang langsung di **`Magi-Casper`** (karena trafik satu switch tidak melewati router `Fuyutsuki`). Casper sendiri tetap boleh mem-ping siapa saja dan layanan **TCP port 5000** tetap berjalan.

### Cara Uji
1. Dari **`Magi-Balthasar`** (`192.221.4.67`) dan **`Lilith`** (`192.221.4.82`), jalankan `ping -c 3 192.221.4.66` → **harus gagal (100% packet loss)**.
2. Dari **`Magi-Casper`**, jalankan `ping -c 3 192.221.4.67` dan `ping -c 3 192.221.4.82` → **keduanya harus berhasil (0% packet loss)**.
3. Kirim pesan lewat `nc` ke `192.221.4.66 5000` → **harus tetap diterima Casper**.

### Script Konfigurasi (Console `Magi-Casper`)
```sh
cat << 'EOF' > /root/magi-casper.sh
#!/bin/sh
# Mengatur DNS resolver agar bisa me-resolve nama domain
echo "nameserver 8.8.8.8" > /etc/resolv.conf
# Memasang/memperbarui default gateway ke Fuyutsuki tanpa mendobel rute
ip route replace default via 192.221.4.65

# Membersihkan rule lama di chain INPUT dan menyetel policy default ACCEPT
iptables -F INPUT
iptables -P INPUT ACCEPT

# Mengizinkan trafik internal loopback (127.0.0.1)
iptables -A INPUT -i lo -j ACCEPT
# Membuang secara diam-diam (DROP) semua ping masuk (hanya echo-request/type 8)
# Paket echo-reply (type 0) tetap lolos sehingga ping keluar dari Casper tetap berhasil
iptables -A INPUT -p icmp --icmp-type echo-request -j DROP

# Menghentikan listener TCP 5000 lama agar tidak menumpuk saat script dijalankan ulang
pkill -f "nc -l -p 5000" 2>/dev/null || true
# Menyalakan listener TCP 5000 di background agar proses boot tidak hang
nohup sh -c 'while true; do nc -l -p 5000 >> /tmp/casper_5000.log 2>&1; done' </dev/null >/dev/null 2>&1 &
# Mengembalikan exit code 0 agar ifup GNS3 menganggap proses berhasil
exit 0
EOF
chmod +x /root/magi-casper.sh
sh /root/magi-casper.sh
```

### Perintah Uji
```sh
# Di Magi-Balthasar & Lilith (harus 100% packet loss)
ping -c 3 192.221.4.66

# Di Magi-Casper (keduanya harus 0% packet loss)
ping -c 3 192.221.4.67
ping -c 3 192.221.4.82
```

---

## Soal 12 — Teknisi yang Kelewat Semangat (Sabotase `break_fw.sh`)

### Tujuan Soal
Menjalankan script sabotase `break_fw.sh` di **`Magi-Casper`**, menemukan **semua penyebab** kenapa Casper tidak bisa `ping 8.8.8.8`, tidak bisa `apt-get update`, dan `Unit-00` tidak bisa mengakses TCP `5000`, lalu memperbaikinya **tanpa membatalkan tujuan hardening** (**policy `INPUT` wajib tetap `DROP`** dan semua lalu lintas masuk yang tidak diizinkan termasuk ping tetap ditolak).

#### Analisis 4 Penyebab Kerusakan di `break_fw.sh`
1. **Policy `INPUT` = `DROP` tanpa rule `ESTABLISHED,RELATED`** → semua paket balasan dari koneksi yang dimulai Casper (ping keluar, DNS, HTTP/HTTPS `apt-get update`) langsung di-`DROP`.
2. **`iptables -A INPUT -p icmp -j DROP` memblokir semua tipe ICMP** (bukan hanya `echo-request`) → balasan `echo-reply` dari `ping 8.8.8.8` ikut terbuang.
3. **`iptables -A OUTPUT -p udp --dport 53 -j DROP` memblokir DNS keluar** → `apt-get update` gagal me-resolve domain `deb.debian.org`.
4. **Tidak ada rule `ACCEPT` untuk TCP port `5000` di `INPUT`** → koneksi `nc` dari `Unit-00` ke TCP `5000` dibuang oleh policy `INPUT DROP`.

### Cara Uji
1. **Sebelum perbaikan:** Jalankan `sh /root/break-fw.sh` lalu cek `iptables -S`, `ping -c 3 8.8.8.8` (**gagal**), `apt-get update` (**gagal**), dan `nc` dari `Unit-00` ke `192.221.4.66 5000` (**gagal**).
2. **Sesudah perbaikan:**
   - Cek `iptables -S` di `Magi-Casper` → pastikan **`-P INPUT DROP`** tetap aktif.
   - Jalankan `ping -c 3 8.8.8.8` dan `apt-get update` di `Magi-Casper` → **harus berhasil**.
   - Jalankan `nc` dari **`Unit-00`** (`192.221.4.76`) ke `192.221.4.66 5000` → **harus berhasil**.
   - Jalankan `ping -c 3 192.221.4.66` dari **`Magi-Balthasar`** → **harus tetap gagal**.

### Script Perbaikan & Auto-Start (Console `Magi-Casper`)
```sh
# === Tahap 1: Jalankan sabotase untuk dokumentasi sebelum perbaikan ===
sh /root/break-fw.sh
iptables -S

# === Tahap 2: Perbaikan langsung 1-per-1 atas rule break_fw.sh (INPUT tetap DROP) ===
# Menghapus blokir DNS keluar di OUTPUT agar apt-get update dapat me-resolve domain
iptables -D OUTPUT -p udp --dport 53 -j DROP
# Menghapus blokir seluruh ICMP di INPUT agar echo-reply ping keluar tidak ikut dibuang
iptables -D INPUT -p icmp -j DROP
# Mengizinkan balasan koneksi yang dimulai Casper (ping 8.8.8.8, DNS, apt-get update)
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
# Mengizinkan koneksi masuk khusus ke layanan TCP 5000 (Unit-00)
iptables -A INPUT -p tcp --dport 5000 -j ACCEPT
```

```sh
# === Tahap 3: Simpan hasil perbaikan permanen & auto-start saat GNS3 dinyalakan ===
cat << 'EOF' > /root/magi-casper.sh
#!/bin/sh
# Mengatur DNS dan default gateway ke Fuyutsuki
echo "nameserver 8.8.8.8" > /etc/resolv.conf
ip route replace default via 192.221.4.65

# Membersihkan rule lama di INPUT & OUTPUT agar idempoten
iptables -F INPUT
iptables -F OUTPUT

# Mempertahankan hardening: policy INPUT tetap DROP, OUTPUT tetap ACCEPT
iptables -P INPUT DROP
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT

# 1. Mengizinkan trafik internal loopback
iptables -A INPUT -i lo -j ACCEPT
# 2. Mengizinkan balasan koneksi keluar Casper (ping 8.8.8.8, DNS, HTTP/HTTPS apt-get update)
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
# 3. Mengizinkan hanya layanan TCP 5000 (ping masuk & port lain otomatis ditolak oleh INPUT DROP)
iptables -A INPUT -p tcp --dport 5000 -j ACCEPT

# Menyalakan listener TCP 5000 di background secara non-blocking
pkill -f "nc -l -p 5000" 2>/dev/null || true
nohup sh -c 'while true; do nc -l -p 5000 >> /tmp/casper_5000.log 2>&1; done' </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /root/magi-casper.sh

# Menyimpan IP statis & memanggil script otomatis saat container dinyalakan di GNS3
cat << 'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
	address 192.221.4.66
	netmask 255.255.255.248
	gateway 192.221.4.65
	up echo nameserver 8.8.8.8 > /etc/resolv.conf
	up [ -f /root/magi-casper.sh ] && sh /root/magi-casper.sh || true
EOF
```

### Perintah Uji
```sh
# Di Magi-Casper: cek -P INPUT DROP aktif, ping & apt-get update berhasil
iptables -S
ping -c 3 8.8.8.8
apt-get update

# Di Unit-00 (192.221.4.76): kirim pesan ke port 5000 Casper (harus berhasil / exit=0)
echo "Halo Casper dari Unit-00" | nc -w 3 192.221.4.66 5000; echo "exit=$?"
# Cek pesan diterima di Magi-Casper:
cat /tmp/casper_5000.log

# Di Magi-Balthasar (192.221.4.67): ping masuk tetap ditolak
ping -c 3 192.221.4.66
```

---

## Soal 13 — Brankas Balthasar

### Tujuan Soal
Membatasi akses ke layanan **TCP port `5000` dan `5001`** di **`Magi-Balthasar`** (`192.221.4.67`) agar **hanya `Magi-Casper` dan seluruh `Pilot`** (`Unit-01`, `Unit-02`, `Unit-00`, `Sachiel`) yang boleh menyambung. Semua node lain — termasuk tetangga satu switch (`Magi-Melchior`) — harus **langsung ditolak seketika** (`REJECT --reject-with tcp-reset`, bukan `DROP` yang menggantung sampai timeout). Lalu lintas lain dan `ping 8.8.8.8` dari Balthasar tidak boleh terganggu.

### Cara Uji
1. Dari **`Unit-01`** (`192.221.4.74`): `nc` ke `192.221.4.67` port `5000` dan `5001` → **berhasil**.
2. Dari **`Lilith`** (`192.221.4.82`) dan **`Magi-Melchior`** (`192.221.4.68`): `time nc -w 5 192.221.4.67 5000` dan `5001` → **langsung ditolak seketika (`< 0.1` detik)**.
3. Dari **`Magi-Balthasar`**: `ping -c 3 8.8.8.8` → **berhasil**.

### Script Konfigurasi (Console `Magi-Balthasar`)
```sh
cat << 'EOF' > /root/magi-balthasar.sh
#!/bin/sh
# Mengatur DNS dan default gateway ke Fuyutsuki
echo "nameserver 8.8.8.8" > /etc/resolv.conf
ip route replace default via 192.221.4.65

# Membersihkan INPUT dan mempertahankan policy ACCEPT agar trafik selain TCP 5000/5001 tetap bebas
iptables -F INPUT
iptables -P INPUT ACCEPT

# Mengizinkan hanya Casper (.4.66) dan semua Pilot: Unit-01 (.4.74), Unit-02 (.4.75), Unit-00 (.4.76), Sachiel (.3.130)
for IP in 192.221.4.66 192.221.4.74 192.221.4.75 192.221.4.76 192.221.3.130; do
    iptables -A INPUT -p tcp -s "$IP" -m multiport --dports 5000,5001 -j ACCEPT
done

# Menolak seketika node lain (termasuk Melchior satu switch & Lilith) dengan TCP RST
iptables -A INPUT -p tcp -m multiport --dports 5000,5001 -j REJECT --reject-with tcp-reset

# Menyalakan listener TCP 5000 dan 5001 di background secara non-blocking
pkill -f "nc -l -p 5000" 2>/dev/null || true
pkill -f "nc -l -p 5001" 2>/dev/null || true
nohup sh -c 'while true; do nc -l -p 5000 >> /tmp/balthasar_5000.log 2>&1; done' </dev/null >/dev/null 2>&1 &
nohup sh -c 'while true; do nc -l -p 5001 >> /tmp/balthasar_5001.log 2>&1; done' </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /root/magi-balthasar.sh
sh /root/magi-balthasar.sh

# Menyimpan IP statis & auto-start saat GNS3 menyala
cat << 'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
	address 192.221.4.67
	netmask 255.255.255.248
	gateway 192.221.4.65
	up echo nameserver 8.8.8.8 > /etc/resolv.conf
	up [ -f /root/magi-balthasar.sh ] && sh /root/magi-balthasar.sh || true
EOF
```

### Perintah Uji
```sh
# Di Unit-01 (harus berhasil / exit=0)
echo "tes 5000" | nc -w 3 192.221.4.67 5000; echo "exit=$?"
echo "tes 5001" | nc -w 3 192.221.4.67 5001; echo "exit=$?"

# Di Lilith & Magi-Melchior (harus ditolak seketika < 0.1s, exit != 0)
time nc -w 5 192.221.4.67 5000; echo "exit=$?"
time nc -w 5 192.221.4.67 5001; echo "exit=$?"

# Di Magi-Balthasar (ping internet tetap berhasil)
ping -c 3 8.8.8.8
```

---

## Soal 14 — Jam Kunjungan Sang Pinguin

### Tujuan Soal
Membatasi akses **`ping` (`echo-request`)** dan **TCP port `80`** menuju **`Pen-Pen`** (`192.221.3.194`) berdasarkan jadwal kategori tanpa mengubah jam sistem:
- **Pilot** (`Unit-01`, `Unit-02`, `Unit-00`, `Sachiel`): `08.00–16.00 WIB` (`01:00–09:00 UTC`), **Senin–Jumat**.
- **Staf Geofront** (`Lilith`, `Adam`): `17.00–23.00 WIB` (`10:00–16:00 UTC`), **setiap hari**.
- **Terduga Dummy System** (`Entry-Plug`, `Dummy-Plug`, `Spy`): **selalu ditolak**.
- **Lainnya**: **bebas** tanpa batasan.

Seluruh jadwal wajib disimpan dalam 5 variabel di awal script (`PILOT_START`, `PILOT_STOP`, `PILOT_DAYS`, `STAF_START`, `STAF_STOP`) dalam **UTC (`WIB - 7 jam`)** karena modul `-m time` iptables membaca jam UTC.

### Cara Uji
1. Cek jam UTC saat ini di `Pen-Pen` menggunakan `date -u` (**jam sistem tidak boleh diubah**).
2. **Kondisi 1 (Cocok):** Ubah sementara 5 variabel di `/root/pen-pen.sh` agar cocok dengan hari & jam UTC sekarang → jalankan `sh /root/pen-pen.sh` → uji `ping -c 3 192.221.3.194` dari **Unit-01** (**berhasil**), **Lilith** (**berhasil**), dan **Spy** (**gagal**).
3. **Kondisi 2 (Tidak Cocok):** Ubah sementara 5 variabel ke luar jam UTC sekarang → jalankan `sh /root/pen-pen.sh` → uji `ping -c 3 192.221.3.194` dari **Unit-01**, **Lilith**, dan **Spy** (**ketiganya gagal**).
4. Setelah pengujian selesai, kembalikan 5 variabel ke jadwal resmi lalu jalankan `sh /root/pen-pen.sh`.

### Script Konfigurasi (Console `Pen-Pen`)
```sh
cat << 'EOF' > /root/pen-pen.sh
#!/bin/sh
# Variabel jadwal resmi sesuai soal (konversi WIB -> UTC dengan mengurangi 7 jam)
PILOT_START="01:00"                  # 08.00 WIB = 01.00 UTC
PILOT_STOP="09:00"                   # 16.00 WIB = 09.00 UTC
PILOT_DAYS="Mon,Tue,Wed,Thu,Fri"     # Hanya Senin sampai Jumat
STAF_START="10:00"                   # 17.00 WIB = 10.00 UTC
STAF_STOP="16:00"                    # 23.00 WIB = 16.00 UTC

# Mengatur DNS dan default gateway ke Maya
echo "nameserver 8.8.8.8" > /etc/resolv.conf
ip route replace default via 192.221.3.193

# Membersihkan INPUT agar saat variabel diubah untuk uji coba rule tidak dobel
iptables -F INPUT
# Policy ACCEPT agar kategori "Lainnya" tidak dibatasi
iptables -P INPUT ACCEPT

# 1. Aturan Pilot: Unit-01 (.4.74), Unit-02 (.4.75), Unit-00 (.4.76), Sachiel (.3.130)
for IP in 192.221.4.74 192.221.4.75 192.221.4.76 192.221.3.130; do
    # Izinkan ping masuk & TCP 80 hanya pada jadwal jam dan hari Pilot (UTC)
    iptables -A INPUT -s "$IP" -p icmp --icmp-type echo-request -m time --utc --timestart "$PILOT_START" --timestop "$PILOT_STOP" --weekdays "$PILOT_DAYS" -j ACCEPT
    iptables -A INPUT -s "$IP" -p tcp --dport 80 -m time --utc --timestart "$PILOT_START" --timestop "$PILOT_STOP" --weekdays "$PILOT_DAYS" -j ACCEPT
    # Tolak ping masuk & TCP 80 dari Pilot di luar jadwal
    iptables -A INPUT -s "$IP" -p icmp --icmp-type echo-request -j DROP
    iptables -A INPUT -s "$IP" -p tcp --dport 80 -j DROP
done

# 2. Aturan Staf Geofront: Lilith (.4.82), Adam (.4.83) — berlaku setiap hari
for IP in 192.221.4.82 192.221.4.83; do
    # Izinkan ping masuk & TCP 80 hanya pada jam kunjungan Staf (UTC)
    iptables -A INPUT -s "$IP" -p icmp --icmp-type echo-request -m time --utc --timestart "$STAF_START" --timestop "$STAF_STOP" -j ACCEPT
    iptables -A INPUT -s "$IP" -p tcp --dport 80 -m time --utc --timestart "$STAF_START" --timestop "$STAF_STOP" -j ACCEPT
    # Tolak ping masuk & TCP 80 dari Staf di luar jam kunjungan
    iptables -A INPUT -s "$IP" -p icmp --icmp-type echo-request -j DROP
    iptables -A INPUT -s "$IP" -p tcp --dport 80 -j DROP
done

# 3. Aturan Terduga Dummy System: Entry-Plug (.4.50), Dummy-Plug (.4.51), Spy (.4.102)
for IP in 192.221.4.50 192.221.4.51 192.221.4.102; do
    # Selalu tolak ping masuk & TCP 80 kapan pun
    iptables -A INPUT -s "$IP" -p icmp --icmp-type echo-request -j DROP
    iptables -A INPUT -s "$IP" -p tcp --dport 80 -j DROP
done

# Deteksi dukungan flag -q pada nc (netcat-traditional vs busybox nc)
if nc -h 2>&1 | grep -q -- '-q'; then NC_Q="-q 1"; else NC_Q=""; fi
# Menyalakan listener TCP 80 (Soal 8) & TCP 9000 (Soal 17) secara background non-blocking
pkill -f "nc -l -p 80" 2>/dev/null || true
pkill -f "nc -l -p 9000" 2>/dev/null || true
nohup sh -c "while true; do printf 'Welcome to %s\n' \"\$(hostname)\" | nc -l -p 80 $NC_Q; done" </dev/null >/dev/null 2>&1 &
nohup sh -c 'while true; do nc -l -p 9000 >> /tmp/penpen_9000.log 2>&1; done' </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /root/pen-pen.sh
sh /root/pen-pen.sh

# Menyimpan IP statis & auto-start saat GNS3 menyala
cat << 'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
	address 192.221.3.194
	netmask 255.255.255.224
	gateway 192.221.3.193
	up echo nameserver 8.8.8.8 > /etc/resolv.conf
	up [ -f /root/pen-pen.sh ] && sh /root/pen-pen.sh || true
EOF
```

### Perintah Uji
```sh
# Di Pen-Pen: cek jam UTC saat ini sebelum mengubah sementara variabel jadwal
date -u

# Jalankan di Unit-01, Lilith, dan Spy pada Kondisi 1 (cocok) dan Kondisi 2 (tidak cocok):
ping -c 3 192.221.3.194
```

---

## Soal 15 — Banjir Ping di Pusat Komando

### Tujuan Soal
Membatasi **`Tokyo3-Core`** (`192.221.4.106`) agar hanya menjawab maksimal **5 ping per detik** dan membuang (`DROP`) kelebihannya. Aturan hanya boleh mengenai paket **`--icmp-type echo-request`** di chain `INPUT` agar tidak mengganggu ping di bawah batas maupun `echo-reply` dari ping yang dikirim oleh Tokyo3-Core sendiri. Urutan rule **`ACCEPT` ber-limit wajib berada tepat di atas rule `DROP`**.

### Cara Uji
1. Reset counter di `Tokyo3-Core` dengan `iptables -Z INPUT`.
2. Dari **`Lilith`** (`192.221.4.82`), jalankan ping rapat `ping -i 0.1 -c 50 192.221.4.106` → sebagian paket harus hilang (*packet loss*).
3. Cek `iptables -L INPUT -n -v` di `Tokyo3-Core` → **counter (`pkts`) pada rule `DROP` icmp echo-request harus naik**.
4. Tunggu **jeda minimal 3 detik** (`sleep 3`), lalu jalankan ping biasa `ping -c 5 192.221.4.106` dari `Lilith` → **0% packet loss (semuanya berhasil)**.
5. Jalankan ping rapat dari `Tokyo3-Core` ke `Lilith` (`ping -i 0.1 -c 20 192.221.4.82`) → **semuanya berhasil** (ping keluar tidak dibatasi).

### Script Konfigurasi (Console `Tokyo3-Core`)
```sh
cat << 'EOF' > /root/tokyo3-core.sh
#!/bin/sh
# Mengatur DNS dan default gateway ke Gendo
echo "nameserver 8.8.8.8" > /etc/resolv.conf
ip route replace default via 192.221.4.105

# Membersihkan chain INPUT agar urutan rule selalu bersih & idempoten
iptables -F INPUT
iptables -P INPUT ACCEPT

# 1. Mengizinkan ping masuk (khusus echo-request) maksimal 5 paket/detik dengan burst 5
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 5/sec --limit-burst 5 -j ACCEPT
# 2. Membuang semua kelebihan ping masuk di atas batas 5/detik (harus tepat di bawah rule limit)
iptables -A INPUT -p icmp --icmp-type echo-request -j DROP
exit 0
EOF
chmod +x /root/tokyo3-core.sh
sh /root/tokyo3-core.sh
```

### Perintah Uji
```sh
# Di Tokyo3-Core: reset counter agar hasil pembacaan bersih
iptables -Z INPUT

# Di Lilith: uji ping rapat (sebagian hilang), jeda minimal 3 detik, lalu ping biasa (0% loss)
ping -i 0.1 -c 50 192.221.4.106
sleep 3
ping -c 5 192.221.4.106

# Di Tokyo3-Core: cek counter rule DROP naik & buktikan ping keluar tidak dibatasi
iptables -L INPUT -n -v
ping -i 0.1 -c 20 192.221.4.82
```

---

## Soal 16 — Pencuri yang Mencoba Setiap Pintu

### Tujuan Soal
Mencatat dan memblokir seketika setiap percobaan koneksi TCP dari **`Dummy-Plug`** (`192.221.4.51`) ke port sensitif **`22`, `23`, dan `3306`** di **`Tokyo3-Core`** (`192.221.4.106`). Paket dicatat terlebih dahulu dengan **`-j LOG --log-prefix "SCAN-NERV: "`** (*non-terminating target*) lalu langsung ditolak dengan **`-j REJECT --reject-with tcp-reset`**. Port **`80`** (`Welcome to Tokyo3-Core`), port **`8080`** (`syifa imutz`), klien lain, serta rule rate-limit Soal 15 harus tetap berjalan.

### Cara Uji
1. Dari **`Dummy-Plug`** (`192.221.4.51`):
   - `time nc -w 3 192.221.4.106 22`, `23`, dan `3306` → **ketiganya langsung ditolak seketika (`< 0.1` detik)**.
   - `nc -w 3 192.221.4.106 80` → berhasil menjawab **`Welcome to Tokyo3-Core`**.
   - `nc -w 3 192.221.4.106 8080` → berhasil menjawab **`syifa imutz`**.
2. Di **`Tokyo3-Core`**: jalankan `iptables -L INPUT -n -v` → tunjukkan **counter (`pkts`) pada rule `LOG` prefix `SCAN-NERV:` naik** (minimal 3 paket untuk 3 port yang dicoba).

### Script Konfigurasi (Console `Tokyo3-Core` — Memperbarui `/root/tokyo3-core.sh` + Auto-Start)
```sh
cat << 'EOF' > /root/tokyo3-core.sh
#!/bin/sh
# Mengatur DNS dan default gateway ke Gendo
echo "nameserver 8.8.8.8" > /etc/resolv.conf
ip route replace default via 192.221.4.105

# Membersihkan chain INPUT agar idempoten saat dijalankan ulang / Soal 20
iptables -F INPUT
iptables -P INPUT ACCEPT

# Mempertahankan aturan Soal 15 (limit ping masuk maks 5/detik)
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 5/sec --limit-burst 5 -j ACCEPT
iptables -A INPUT -p icmp --icmp-type echo-request -j DROP

# Soal 16 (Langkah 1): Mencatat percobaan TCP dari Dummy-Plug (.4.51) ke port 22, 23, 3306 dengan prefix SCAN-NERV:
iptables -A INPUT -p tcp -s 192.221.4.51 -m multiport --dports 22,23,3306 -j LOG --log-prefix "SCAN-NERV: "
# Soal 16 (Langkah 2): Menolak seketika dengan TCP RST setelah dicatat (port 80, 8080, & klien lain tidak terganggu)
iptables -A INPUT -p tcp -s 192.221.4.51 -m multiport --dports 22,23,3306 -j REJECT --reject-with tcp-reset

# Deteksi dukungan flag -q pada nc (netcat-traditional vs busybox nc)
if nc -h 2>&1 | grep -q -- '-q'; then NC_Q="-q 1"; else NC_Q=""; fi
# Menyalakan listener TCP 80 & 8080 (Soal 8) di background secara non-blocking
pkill -f "nc -l -p 80" 2>/dev/null || true
pkill -f "nc -l -p 8080" 2>/dev/null || true
nohup sh -c "while true; do printf 'Welcome to %s\n' \"\$(hostname)\" | nc -l -p 80 $NC_Q; done" </dev/null >/dev/null 2>&1 &
nohup sh -c "while true; do printf 'syifa imutz\n' | nc -l -p 8080 $NC_Q; done" </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /root/tokyo3-core.sh
sh /root/tokyo3-core.sh

# Menyimpan IP statis & auto-start saat GNS3 menyala
cat << 'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
	address 192.221.4.106
	netmask 255.255.255.252
	gateway 192.221.4.105
	up echo nameserver 8.8.8.8 > /etc/resolv.conf
	up [ -f /root/tokyo3-core.sh ] && sh /root/tokyo3-core.sh || true
EOF
```

### Perintah Uji
```sh
# Di Dummy-Plug (192.221.4.51): port 22, 23, 3306 langsung ditolak (< 0.1s), port 80 & 8080 berhasil
time nc -w 3 192.221.4.106 22; echo "exit=$?"
time nc -w 3 192.221.4.106 23; echo "exit=$?"
time nc -w 3 192.221.4.106 3306; echo "exit=$?"
nc -w 3 192.221.4.106 80
nc -w 3 192.221.4.106 8080

# Di Tokyo3-Core: tampilkan counter rule LOG prefix SCAN-NERV: dan rule REJECT yang naik
iptables -L INPUT -n -v
```

---

## Soal 17 — Sihir Hitam di Jalur Paket

### Tujuan Soal
Mengalihkan diam-diam (**DNAT**) setiap koneksi **TCP** dari **`Magi-Casper`** (`192.221.4.66`) menuju **`Zeruel`** (`192.221.4.90`) di router **`Fuyutsuki`** (gateway `Switch-Terminal`) supaya sampai di **`Pen-Pen`** (`192.221.3.194`). Karena jalur balasan `Pen-Pen → Maya → Fuyutsuki → Casper` simetris melalui `Fuyutsuki`, *conntrack* otomatis melakukan *reverse-DNAT* sehingga balasan tetap terlihat datang dari `Zeruel`. **Ping (ICMP) tidak dialihkan.**

### Cara Uji
1. Nyalakan listener port `9000` (`nc -l -p 9000`) di **`Pen-Pen`** dan **`Zeruel`**.
2. Dari **`Magi-Casper`**, kirim pesan ke `192.221.4.90 9000` dan **biarkan koneksi terbuka sementara**.
3. Buktikan pesan muncul di terminal **`Pen-Pen`**, bukan di **`Zeruel`**.
4. Di **`Fuyutsuki`**, tampilkan tabel `conntrack` yang memperlihatkan translasi tujuan `192.221.4.90` → `192.221.3.194`.
5. Uji `ping -c 3 192.221.4.90` dari `Magi-Casper` → tetap sampai ke `Zeruel` (tidak dialihkan).

### Script Konfigurasi (Console `Fuyutsuki`)
```sh
cat << 'EOF' > /root/fuyutsuki.sh
#!/bin/sh
# Mengaktifkan IP forwarding agar Fuyutsuki meneruskan paket antar-interface
sysctl -w net.ipv4.ip_forward=1 >/dev/null
# Mengatur DNS resolver
echo "nameserver 8.8.8.8" > /etc/resolv.conf

# Memasang rute statis Fuyutsuki dengan 'replace' agar idempoten (aman untuk Soal 20)
ip route replace default via 192.221.4.117             # Default route ke atas (Gendo)
ip route replace 192.221.3.192/27 via 192.221.4.150    # Rute ke Switch-Medic (via Maya)
ip route replace 192.221.4.80/29 via 192.221.4.130     # Rute ke Switch-Dogma (via Toji)

# Membersihkan chain PREROUTING di tabel nat agar rule DNAT tidak dobel
iptables -t nat -F PREROUTING
# Soal 17: Mengubah tujuan (DNAT) semua koneksi TCP dari Casper (.4.66) ke Zeruel (.4.90) -> Pen-Pen (.3.194)
# Tanpa --dport agar berlaku untuk semua port TCP, dan -p tcp agar ICMP (ping) tidak dialihkan
iptables -t nat -A PREROUTING -p tcp -s 192.221.4.66 -d 192.221.4.90 -j DNAT --to-destination 192.221.3.194
exit 0
EOF
chmod +x /root/fuyutsuki.sh
sh /root/fuyutsuki.sh

# Menambahkan pemanggilan auto-start di baris akhir /etc/network/interfaces Fuyutsuki
grep -q 'fuyutsuki.sh' /etc/network/interfaces || echo '	up [ -f /root/fuyutsuki.sh ] && sh /root/fuyutsuki.sh || true' >> /etc/network/interfaces
```

### Perintah Uji
```sh
# 1. Di Pen-Pen: matikan listener background dulu, lalu nyalakan listener live
pkill -f "nc -l -p 9000" 2>/dev/null || true
nc -l -p 9000

# 2. Di Zeruel: nyalakan listener live
nc -l -p 9000

# 3. Di Magi-Casper: sambungkan ke IP Zeruel port 9000, ketik pesan (biarkan koneksi terbuka dulu)
nc 192.221.4.90 9000

# 4. Di Fuyutsuki (saat koneksi masih terbuka): tampilkan tabel conntrack
conntrack -L | grep 9000 || cat /proc/net/nf_conntrack | grep 9000

# 5. Di Magi-Casper: buktikan ping tidak ikut dialihkan
ping -c 3 192.221.4.90
```

---

## Soal 18 — Gerbang Monolith dan Radar

### Tujuan Soal
Mengamankan zona sensitif (**`Switch-Monolith`** `192.221.4.88/29` dan **`Switch-Radar`** `192.221.4.56/29`) di router **`Shigeru`**. Node di dalam zona boleh memulai koneksi ke mana saja beserta menerima balasannya, sedangkan node di luar zona **tidak boleh memulai koneksi ke dalam zona**, dengan satu pengecualian: **`ping` (`echo-request`) dari subnet `Switch-Terminal` (`192.221.4.64/29`)** boleh masuk. Penolakan dilakukan berdasarkan **arah datangnya paket (`-i $IF_GENDO`)** tanpa menulis subnet luar satu per satu agar subnet baru langsung ikut terblokir.

### Cara Uji
1. Dari **`Magi-Casper`** (`192.221.4.66`, bagian dari `192.221.4.64/29`): `ping -c 3 192.221.4.90` (Zeruel) → **berhasil**.
2. Dari **`Lilith`** (`192.221.4.82`): `ping -c 3 192.221.4.90` (Zeruel) → **gagal (100% packet loss)**.
3. Dari **`Zeruel`** (`192.221.4.90`): `ping -c 3 192.221.4.82` (Lilith) dan `ping -c 3 8.8.8.8` → **berhasil**.

### Script Konfigurasi (Console `Shigeru`)
```sh
cat << 'EOF' > /root/shigeru.sh
#!/bin/sh
# Mengaktifkan IP forwarding dan DNS resolver
sysctl -w net.ipv4.ip_forward=1 >/dev/null
echo "nameserver 8.8.8.8" > /etc/resolv.conf

# Memasang rute statis Shigeru dengan 'replace' agar idempoten
ip route replace default via 192.221.4.121            # Default route ke atas (Gendo)
ip route replace 192.221.4.56/29 via 192.221.4.154    # Rute ke Switch-Radar (via Makoto)

# Mendeteksi otomatis nama interface Shigeru yang menghadap Gendo dari tabel default route
IF_GENDO=$(ip route show default | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')
IF_GENDO="${IF_GENDO:-eth0}"

# Membersihkan chain FORWARD agar rule bersih & idempoten
iptables -F FORWARD
iptables -P FORWARD ACCEPT

# 1. Mengizinkan balasan koneksi yang dimulai oleh node di dalam zona sensitif
iptables -A FORWARD -i "$IF_GENDO" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
# 2. Pengecualian tunggal: mengizinkan ping (echo-request) dari subnet Switch-Terminal (192.221.4.64/29)
iptables -A FORWARD -i "$IF_GENDO" -s 192.221.4.64/29 -p icmp --icmp-type echo-request -j ACCEPT
# 3. Menolak semua koneksi baru lain yang datang dari arah Gendo (otomatis memblokir subnet baru juga)
iptables -A FORWARD -i "$IF_GENDO" -j DROP
exit 0
EOF
chmod +x /root/shigeru.sh
sh /root/shigeru.sh
```

### Perintah Uji
```sh
# Di Magi-Casper (harus berhasil)
ping -c 3 192.221.4.90

# Di Lilith (harus gagal / 100% packet loss)
ping -c 3 192.221.4.90

# Di Zeruel (koneksi keluar dari dalam zona harus berhasil)
ping -c 3 192.221.4.82
ping -c 3 8.8.8.8
```

---

## Soal 19 — Hukuman untuk Sang Pengkhianat

### Tujuan Soal
Mengisolasi total **`Armisael`** (`192.221.4.91`) agar tidak bisa berkomunikasi dengan siapa pun (dunia luar, gateway `Shigeru`, maupun tetangga satu switch `Zeruel`), **tanpa memasang isolasi di dalam Armisael**, dan **tanpa menghukum `Zeruel`** (`192.221.4.90`).
- **Di `Shigeru`**: memblokir lalu lintas `Armisael` ke gateway (`INPUT`/`OUTPUT`) dan ke seluruh jaringan luar (`FORWARD`), ditaruh **di paling atas sebelum rule Soal 18** agar pengecualian Terminal tidak meloloskan trafik Armisael.
- **Di `Zeruel`**: memblokir komunikasi langsung Layer 2 dengan `Armisael` (`INPUT`/`OUTPUT`) karena trafik antar-node satu switch tidak melewati router `Shigeru`.

### Cara Uji
1. Nyalakan listener `nc -l -p 9000` di **`Armisael`**, **`Zeruel`**, dan **`Lilith`**.
2. Cek `iptables -S` di **`Armisael`** → **harus kosong** (bukti isolasi tidak dikerjakan di Armisael).
3. Dari **`Armisael`**: `ping` dan `nc` ke **Seele** (`8.8.8.8` TCP `53`), **`Zeruel`** (`192.221.4.90` TCP `9000`), **`Lilith`** (`192.221.4.82` TCP `9000`), serta `ping` ke gateway **`Shigeru`** (`192.221.4.89`) → **semuanya wajib gagal**.
4. Dari **`Zeruel`**: `ping` dan `nc` ke **Seele** (`8.8.8.8` TCP `53`) dan **`Lilith`** (`192.221.4.82` TCP `9000`) → **semuanya wajib berhasil**.

### Script Konfigurasi

#### A. Di Console `Shigeru` (Memperbarui `/root/shigeru.sh` + Auto-Start)
```sh
cat << 'EOF' > /root/shigeru.sh
#!/bin/sh
ARMISAEL="192.221.4.91"

# Mengaktifkan IP forwarding dan DNS resolver
sysctl -w net.ipv4.ip_forward=1 >/dev/null
echo "nameserver 8.8.8.8" > /etc/resolv.conf

# Memasang rute statis Shigeru dengan 'replace' agar idempoten (Soal 20)
ip route replace default via 192.221.4.121            # Default route ke Gendo
ip route replace 192.221.4.56/29 via 192.221.4.154    # Rute ke Switch-Radar (via Makoto)

# Mendeteksi otomatis interface Shigeru yang menghadap Gendo
IF_GENDO=$(ip route show default | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')
IF_GENDO="${IF_GENDO:-eth0}"

# Membersihkan chain INPUT, OUTPUT, dan FORWARD agar idempoten
iptables -F INPUT
iptables -F OUTPUT
iptables -F FORWARD
iptables -P INPUT ACCEPT
iptables -P OUTPUT ACCEPT
iptables -P FORWARD ACCEPT

# Soal 19: Isolasi total Armisael (.4.91) — WAJIB berada paling atas sebelum rule Soal 18
# Memblokir semua paket antara Armisael dan gateway Shigeru sendiri
iptables -A INPUT -s "$ARMISAEL" -j DROP
iptables -A OUTPUT -d "$ARMISAEL" -j DROP
# Memblokir semua lalu lintas keluar & masuk Armisael yang melintas Shigeru (termasuk dari Terminal)
iptables -A FORWARD -s "$ARMISAEL" -j DROP
iptables -A FORWARD -d "$ARMISAEL" -j DROP

# Mempertahankan aturan Soal 18 (Gerbang Zona Sensitif)
iptables -A FORWARD -i "$IF_GENDO" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -i "$IF_GENDO" -s 192.221.4.64/29 -p icmp --icmp-type echo-request -j ACCEPT
iptables -A FORWARD -i "$IF_GENDO" -j DROP
exit 0
EOF
chmod +x /root/shigeru.sh
sh /root/shigeru.sh

# Menambahkan pemanggilan auto-start di baris akhir /etc/network/interfaces Shigeru
grep -q 'shigeru.sh' /etc/network/interfaces || echo '	up [ -f /root/shigeru.sh ] && sh /root/shigeru.sh || true' >> /etc/network/interfaces
```

#### B. Di Console `Zeruel` (`192.221.4.90`)
```sh
cat << 'EOF' > /root/zeruel.sh
#!/bin/sh
ARMISAEL="192.221.4.91"

# Mengatur DNS dan default gateway ke Shigeru
echo "nameserver 8.8.8.8" > /etc/resolv.conf
ip route replace default via 192.221.4.89

# Membersihkan INPUT & OUTPUT agar idempoten
iptables -F INPUT
iptables -F OUTPUT
iptables -P INPUT ACCEPT
iptables -P OUTPUT ACCEPT

# Soal 19: Memblokir komunikasi Layer 2 langsung masuk & keluar dengan tetangga satu switch (Armisael)
iptables -A INPUT -s "$ARMISAEL" -j DROP
iptables -A OUTPUT -d "$ARMISAEL" -j DROP
exit 0
EOF
chmod +x /root/zeruel.sh
sh /root/zeruel.sh

# Menyimpan IP statis & auto-start saat GNS3 menyala
cat << 'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
	address 192.221.4.90
	netmask 255.255.255.248
	gateway 192.221.4.89
	up echo nameserver 8.8.8.8 > /etc/resolv.conf
	up [ -f /root/zeruel.sh ] && sh /root/zeruel.sh || true
EOF
```

#### C. Di Console `Armisael` (`192.221.4.91`) — Tanpa Rule Isolasi
```sh
# Hanya menyimpan IP statis & gateway (isolasi TIDAK boleh dilakukan di dalam Armisael)
cat << 'EOF' > /etc/network/interfaces
auto eth0
iface eth0 inet static
	address 192.221.4.91
	netmask 255.255.255.248
	gateway 192.221.4.89
	up echo nameserver 8.8.8.8 > /etc/resolv.conf
EOF
```

### Perintah Uji
```sh
# Persiapan: jalankan 'nc -l -p 9000' di Armisael, Zeruel, dan Lilith

# Di Armisael (iptables -S harus kosong; semua ping & nc di bawah WAJIB gagal):
iptables -S
ping -c 3 8.8.8.8 && echo OK || echo GAGAL
nc -w 3 8.8.8.8 53; echo "exit=$?"
ping -c 3 192.221.4.90 && echo OK || echo GAGAL
nc -w 3 192.221.4.90 9000; echo "exit=$?"
ping -c 3 192.221.4.82 && echo OK || echo GAGAL
nc -w 3 192.221.4.82 9000; echo "exit=$?"
ping -c 3 192.221.4.89 && echo OK || echo GAGAL

# Di Zeruel (semua ping & nc di bawah WAJIB berhasil):
ping -c 3 8.8.8.8
echo "" | nc -w 3 8.8.8.8 53; echo "exit=$?"
ping -c 3 192.221.4.82
echo "halo dari zeruel" | nc -w 3 192.221.4.82 9000; echo "exit=$?"
```

---