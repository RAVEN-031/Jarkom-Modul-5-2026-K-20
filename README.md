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
