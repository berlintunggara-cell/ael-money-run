# AEL Money Run — Rancangan Map Roblox

Tanggal: 2026-12-20
Untuk: Lomba AEL (Accounting Esport League) 2027

## 1. Maksud & Alasan

AEL 2027 memakai Roblox sebagai game lomba. Penyelenggara ingin **map buatan sendiri**
yang:

- **terbuka untuk umum** — pelajar, mahasiswa jurusan apa pun, dan masyarakat umum,
  bukan hanya mahasiswa akuntansi;
- **bisa dimainkan ramai-ramai** dalam satu server;
- **adil untuk dijadikan lomba** — pemenang ditentukan secara jelas dan otomatis;
- tetap **membawa identitas "Accounting"** tanpa menuntut ilmu akuntansi.

## 2. Tujuan, Bukan Tujuan, Anti-Tujuan

**Tujuan**
- Lomba obby (jalur rintangan) dengan start bersamaan; juara = waktu finis tercepat.
- Tema keuangan/akuntansi terasa di visual, nama zona, dan tantangan ringan.
- Bisa dimainkan di PC dan HP (kontrol bawaan Roblox).
- Hasil lomba tercatat otomatis oleh server dan bisa dibaca panitia.

**Bukan tujuan (versi pertama)**
- Soal akuntansi teknis (jurnal, debit-kredit, laporan keuangan).
- Toko item, monetisasi Robux, sistem level/XP.
- Mode tim / PvP.

**Anti-tujuan** (gagal walau "jalan")
- Orang awam tersangkut di gerbang karena tidak paham akuntansi.
- Pemain bisa curang: melompati checkpoint, memalsukan waktu, menembus gerbang.
- Pemenang ditentukan oleh hal di luar kemampuan bermain (lag, urutan spawn tidak adil).

## 3. Batasan

- Satu server Roblox: **maks. 30 pemain** per ronde (keputusan saya: obby terlalu sesak
  di atas itu; bisa dinaikkan ke 50 lewat pengaturan place). Peserta lebih banyak
  → beberapa sesi/server.
- Semua teks dalam **Bahasa Indonesia**.
- Geometri dibangun dari part dasar Roblox (balok, silinder, bola, teks 3D). Hiasan
  model 3D detail ditambahkan panitia di Studio bila diinginkan.
- Pengerjaan lewat **cara B**: kode ditulis di sesi Claude dan disinkronkan langsung ke
  Roblox Studio di komputer panitia (Rojo + Remote Control).

## 4. Pendekatan yang Dipertimbangkan

### Konsep game
1. Obby race murni — mudah, adil, tapi identitas akuntansi hanya visual.
2. Kuis eliminasi "Debit atau Kredit" — bergantung pada pengetahuan; tidak cocok untuk umum.
3. **Obby + gerbang tantangan "melek uang" ringan — DIPILIH.** Menguji ketangkasan
   ditambah logika uang sehari-hari yang bisa dilakukan siapa saja.
4. Arena tim berebut dokumen — sangat esport, tapi identitas akuntansi tipis dan
   butuh banyak uji keseimbangan.

### Cara pengerjaan
- A. Bangun semua di cloud, serahkan file `.rbxlx`.
- **B. Sinkron langsung ke Studio di komputer panitia — DIPILIH** oleh penyelenggara.
  Panitia melihat hasil seketika dan bisa memberi masukan saat itu juga.
- C. Mengklik di Studio lewat kendali layar — ditolak: lambat, rapuh, tidak tersedia
  dari sesi cloud.

## 5. Desain

### 5.1 Alur ronde
```
LOBBY (papan skor, aturan, hitung mundur)
  → STARTING: semua pemain dipindah ke garis start, gerbang start tertutup, 3-2-1
  → RACING: maks. 8 menit
  → RESULTS: podium 1-2-3 + daftar waktu semua finisher (15 detik)
  → kembali ke LOBBY
```
- Ronde mulai otomatis bila ≥ 2 pemain menunggu (jeda 30 detik), **atau** dimulai
  manual oleh admin panitia (lihat 5.5).
- Pemain yang masuk saat ronde berjalan menunggu di lobby sebagai penonton.

### 5.2 Layout map
```
[LOBBY + Papan Skor]
   ↓
Zona 1 "Kas"        – lompatan di atas tumpukan koin & uang kertas raksasa
   ↓ 🪙 Gerbang 1: kumpulkan koin sampai pas Rp100
Zona 2 "Piutang"    – platform nota & kuitansi yang bergerak/berputar
   ↓ 🧮 Gerbang 2: "Mana yang lebih hemat?"
Zona 3 "Persediaan" – labirin rak gudang & kardus, conveyor belt
   ↓
[FINISH "Neraca Seimbang"] – timbangan raksasa, podium juara
```
- Tiap zona punya checkpoint di awal. Jatuh → kembali ke checkpoint terakhir.
- Tingkat kesulitan naik bertahap; Zona 1 ramah pemula.
- Jalur cukup lebar agar 30 pemain tidak saling menghalangi di awal.

### 5.3 Gerbang tantangan
**Gerbang 1 — "Pas Rp100"**
Koin bernilai Rp10, Rp20, dan Rp50 tersebar di area sebelum gerbang. Tiap pemain
mengumpulkan koinnya sendiri (koin bersifat per-pemain, tidak bisa direbut orang lain).
Tampilan dompet menunjukkan total. Total tepat Rp100 → gerbang terbuka untuk pemain itu.
Lebih dari Rp100 → dompet kosong lagi, kumpulkan ulang.

**Gerbang 2 — "Mana yang lebih hemat?"**
Muncul dua pilihan belanja (mis. "3 roti Rp6.000" vs "5 roti Rp9.000"). Pemain memilih
satu. Benar → gerbang terbuka. Salah → **penalti tertahan 5 detik**, lalu soal baru.
Bank soal ≥ 30 soal, diacak per pemain.

Semua penentuan benar/salah dan pembukaan gerbang dilakukan **di server**.

### 5.4 Pencatatan waktu & keadilan
- Waktu dihitung server dari detik "GO" sampai menyentuh finish.
- Finish hanya sah bila semua checkpoint dilewati berurutan.
- Gerbang: pemain yang belum lolos tidak bisa menembus (server memindahkan pemain
  melewati gerbang saat lolos; gerbang padat bagi yang lain).
- Kecepatan/teleport tidak wajar → posisi dikembalikan ke checkpoint terakhir.
- Semua pemain start di garis yang sama, gerbang start dibuka serentak oleh server.
- Belum finis saat 8 menit habis → tercatat "Tidak Finis" (DNF). Waktu sama persis
  (hingga milidetik) → peringkat sama. *(keputusan saya)*

### 5.5 Mode lomba (panitia)
Format lomba **diputuskan penyelenggara: ronde langsung yang dipandu panitia.**
Juara lomba ditentukan dari hasil ronde langsung, bukan dari papan rekor.

- Daftar **UserId admin** diatur di satu file konfigurasi.
- Admin punya panel kecil: **Mode Lomba ON/OFF**, Mulai ronde, Batalkan ronde,
  Kunci server (tidak ada pemain baru masuk ronde).
- **Mode Lomba ON:** ronde tidak mulai otomatis — hanya admin yang menekan Mulai.
  Pemain baru tidak bisa ikut ronde yang sedang berjalan.
  **Mode Lomba OFF:** ronde berjalan otomatis untuk pemain umum (latihan/main bebas).
  *(keputusan saya)*
- Setelah ronde, hasil (peringkat, nama tampilan, username, waktu, DNF) ditampilkan di
  layar admin dalam format yang bisa difoto/disalin panitia, dan ronde-ronde lomba
  dinomori (Ronde 1, 2, 3, …) agar panitia mudah mencatat babak.

### 5.6 Papan skor
- Papan **ronde ini** di lobby dan podium finish.
- Papan **rekor terbaik sepanjang masa** (OrderedDataStore) untuk pemain umum di luar
  lomba. Waktu dari ronde berstatus lomba juga masuk.

### 5.7 Visual & branding
- Palet: hijau uang, emas koin, putih kertas, biru navy. Logo/warna resmi AEL bisa
  menggantikan palet ini lewat satu file konfigurasi.
- Teks 3D "AEL 2027" di lobby dan finish.

## 6. Diserahkan ke pembangun

- Struktur proyek Rojo, Luau strict, ModuleScript per sistem (RoundService,
  CheckpointService, GateService, TimerService, LeaderboardService, AdminService).
- Geometri map dibuat oleh modul builder yang dijalankan sekali di Studio sehingga part
  tersimpan di file place dan bisa dihias panitia; Workspace tidak dikelola Rojo.
- Detail ukuran rintangan, jumlah platform, kecepatan platform bergerak — diuji
  bersama panitia lewat sinkron langsung.

## 7. Pertanyaan yang sudah dijawab penyelenggara

1. Format lomba → **ronde langsung dipandu panitia** (lihat 5.5).

## 8. Keputusan yang saya ambil (silakan koreksi)

- Maks. 30 pemain per server.
- Durasi ronde maks. 8 menit; penalti salah jawab 5 detik.
- Dua gerbang tantangan (bukan tiga) agar ronde tidak terlalu panjang.
- Bahasa Indonesia untuk semua teks.
- Palet warna sementara sampai ada branding resmi AEL.
- Papan rekor sepanjang masa disertakan sejak versi pertama (untuk pemain umum;
  bukan penentu juara lomba).
- Mode Lomba ON/OFF: saat ON hanya admin yang memulai ronde.
