# Serah-terima: AEL Money Run

Rencana: `docs/superpowers/plans/2026-12-20-ael-money-run.md`
Rancangan: `docs/superpowers/specs/2026-12-20-ael-money-run-design.md`

## Status (2026-12-20, diperbarui sesi Fase 2)

**Fase 1 selesai (Task 1–5).** **Fase 2 berjalan.** `lune run tests/run` → 47 lulus, 0 gagal.

| Task | Hasil |
|---|---|
| 1 | Scaffolding Rojo, `Config.luau`, runner Lune, `CoinWallet` |
| 2 | `QuestionBank` (32 soal, jawaban A14/B18) + sesi soal |
| 3 | `CheckpointTracker`, `MovementGuard` |
| 4 | `Ranking` (peringkat seri, DNF, format hasil) |
| 5 | `RoundStateMachine` |
| 6 | `rokit.toml` (Rojo 7.6.1, Lune 0.11.2), tes hijau, cek `--!strict` bersih, Rojo tersambung ke Studio. ✅ |
| 7 | `MapBuilder` (build + validate), `MapMotionService`, `MapRules` (+3 tes). Playtest panitia: sesuai. ✅ |
| 8 | `Types`, `Remotes`, `RaceService`, `RoundService`, HUD. Playtest Local Server 2 pemain: sesuai. ✅ |
| 9 | `GateService`, `RateLimit`, UI soal, dompet di HUD. Playtest 2 pemain: sesuai. ✅ |
| 10 | Kode selesai: `LeaderboardService`, `AdminService`, `ResultsScreen`, `AdminPanel`, `RoundStateStore`. **Menunggu:** UserId panitia, Studio API access, playtest 3 pemain. |
| 11 | Belum |

## Cara cek tanpa Studio

- Tes logika: `lune run tests/run`
- Tipe `--!strict` dengan definisi Roblox: `scripts/typecheck.sh` (butuh `luau-lsp` di PATH)
- Map: `rojo build -o build.rbxl && lune run scripts/mapcheck build.rbxl [keluaran.rbxl]`
  menjalankan `MapBuilder.build()` + `validate()` di Lune dan bisa menyimpan place berisi kode + map.

## Cara cek di Studio

- Windows: klik dua kali `scripts\mulai-windows.bat` (git pull, rokit install, tes Lune, rojo serve).
- Uji otomatis playtest Task 8–10: Test → Local Server (2–3 pemain), lalu di command bar jendela
  **Server**: `require(game.ServerScriptService.Server.Dev.AutoTest).run()`. Hasil LULUS/GAGAL di Output.

## Keputusan yang sudah diambil (rulings)

- Skrip pembantu skill eksekusi tidak tersedia, sehingga progres dicatat manual (dulu di ledger
  `.superpowers/`, sekarang di file ini).
- Tes Task 2–5 ditulis lebih dulu dan terlihat gagal sebelum implementasi apa pun.
- Belum ada pemeriksa tipe Luau saat Fase 1, sehingga **kesalahan tipe `--!strict` baru akan
  terlihat di Studio** (Script Analysis) pada Task 6. Perbaiki sebelum lanjut.
- Repositori dibuat **publik** oleh penyelenggara. Isi `QuestionBank` (kunci jawaban) bisa
  dibaca siapa saja, jadi sarankan diubah ke Private sebelum lomba.
- Lune untuk sesi lokal: versi **0.11.2** (sama dengan yang dipakai di Fase 1).
- Sesi Fase 2 ternyata berjalan di **cloud Linux**, bukan di komputer panitia, dan folder di
  DESKTOP-QCBABKF tidak tersedia untuk sesi cloud. Kode ditulis & dicek di cloud, di-push ke `main`;
  panitia menjalankan `git pull` + `rojo serve` di Windows untuk playtest.
- Rokit tidak bisa memasang alat dari sesi cloud (api.github.com dibatasi), jadi alat diunduh
  langsung dari rilis GitHub. Rojo dipatok **7.6.1** di `rokit.toml` (Rokit butuh versi persis).
- Studio Script Analysis diganti sementara dengan `luau-lsp analyze` + definisi Roblox.
- Hitungan kombinasi koin untuk `validate` dipisah ke modul murni `Logic/MapRules.luau` agar teruji.
- `Config.PALETTE` ditambah `Cardboard` (kardus) dan `Danger` ("Zona Rugi").
- Tata letak map: jalur lurus ke +X, lantai di Y = 100, lobby di sekitar (0, 100, 0) berpagar,
  start X 140, Gerbang 1 X 381, Gerbang 2 X 611, finis X 846, KillZone di Y = 60.
- Platform bergerak & spinner memakai `PrismaticConstraint`/`HingeConstraint` (server-owned),
  hanya aktif saat game berjalan; conveyor memakai `AssemblyLinearVelocity`.
- Bila `Workspace.Map` belum ada saat Play, server membangunnya otomatis (dengan peringatan).
- Remote tambahan `Notice` (server → pemain, teks pesan singkat) untuk pesan seperti
  "Kumpulkan koin sampai tepat Rp100"; rencana tidak menyediakan remote untuk pesan itu.
- Payload remote didefinisikan di `src/shared/Types.luau`. `RoundState` ditambah
  `waitingCount` & `minPlayers` agar HUD bisa menulis "Menunggu pemain (1/2)".
- Di Studio, jeda lobby memakai `Config.STUDIO_INTERMISSION_SECONDS` (5 detik) lewat
  `RunService:IsStudio()`, jadi angka 30 di Config tidak perlu diubah-ubah saat tes.
- Pemain tidak saling bertabrakan (collision group "Pemain"), sehingga semua pembalap bisa
  start di garis X yang sama (adil) dan tidak saling menghalangi di platform sempit.
- `RaceService.beginRace` dipanggil saat masuk **Starting** dengan `goAt` = akhir hitung mundur,
  agar pemain yang reset saat hitung mundur tetap muncul di garis start.
- Finisher yang keluar sebelum ronde selesai tetap masuk hasil (waktunya sudah sah);
  pembalap yang keluar sebelum finis dihapus dari hasil.
- Pemain yang jatuh ke KillZone tidak dibunuh, melainkan dipindah ke checkpoint terakhir
  (stopwatch tetap jalan). Penonton yang jatuh dikembalikan ke lobby.
- Gerbang: pijakan Gerbang 1 hanya berlaku setelah Checkpoint 1, pijakan Gerbang 2 setelah
  Checkpoint 2. Jawaban soal hanya diterima dalam 40 stud dari pijakan Gerbang 2 dan dibatasi
  4/detik per pemain (`RateLimit`). Koin pemicu "lebih dari Rp100" diabaikan 1,5 detik agar tidak
  langsung terambil lagi. Koin disembunyikan di klien dengan `Transparency` (tidak direplikasi).
- Admin = `Config.ADMIN_USER_IDS` **atau** pemilik game (bila game milik akun pribadi), ditambah
  `Config.STUDIO_ADMIN_USER_IDS = { -1 }` yang hanya berlaku di Studio (Player1 di Local Server).
  Server memberi atribut pemain `AelAdmin` agar klien tahu kapan panel ditampilkan; setiap
  `AdminCommand` tetap diperiksa ulang di server (admin, jenis perintah, boolean, rate limit 5/dtk).
- Tombol "Batalkan ronde" harus ditekan dua kali dalam 3 detik (cegah salah klik saat lomba).
- `RoundState` ditambah `locked` agar panel admin bisa menampilkan status Kunci server.
- Klien punya satu pendengar `RoundState` (`src/client/RoundStateStore.luau`): event remote yang tiba
  sebelum ada pendengar hanya diantar ke pendengar pertama, jadi UI lain berlangganan lewat store ini.
- Papan rekor: `UpdateAsync` hanya menulis bila waktu baru lebih cepat; tanpa session lock karena
  nilainya satu angka minimum per pemain (aman dari balapan antarserver). Papan diperbarui tiap
  60 detik dan 8 detik setelah ada kiriman waktu. Waktu ronde lomba juga masuk papan rekor.
- Uji otomatis `src/server/Dev/AutoTest.luau` (khusus Studio, `assert(RunService:IsStudio())`) memakai
  fungsi server yang dibuka untuknya: `GateService.submitAnswer/walletTotal/sessionFor`,
  `AdminService.handleCommand/lastResults`, `RaceService.setMovementGuardEnabled`. Fungsi ini hanya
  terjangkau dari server; remote tetap memakai handler yang sama (validasi tidak berubah).
- Papan `RoundBoard` di lobby menampilkan maksimal 12 baris hasil ronde terakhir.
- Tambahan di lobby: papan aturan dan papan `RoundBoard` (hasil ronde terakhir, diisi Task 10).

## Penyesuaian Task 6 untuk sesi lokal

Rencana menulis Task 6 untuk Remote Control. Di sesi lokal:
- Step 1 (`list_computer_folders` / `request_computer_folder`): **lewati**.
- Step 3 (salin file lewat `_host`): **lewati**, karena repositori sudah di-clone di komputer ini.
- Step 2, 4, 5, 6 tetap: pasang Rokit + Rojo 7 + Lune 0.11.2, jalankan `lune run tests/run`,
  jalankan `rojo serve`, dan panitia menekan Connect di plugin Rojo pada Studio.
- Commit langsung ke `main` dan push (sesuai permintaan penyelenggara, tanpa pull request).
