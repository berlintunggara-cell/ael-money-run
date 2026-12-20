# AEL Money Run Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membangun game Roblox "AEL Money Run": lomba obby 3 zona bertema keuangan dengan 2 gerbang tantangan, pencatat waktu di server, mode lomba yang dipandu admin, dan papan skor.

**Architecture:** Semua aturan permainan ditulis sebagai modul Luau murni di `src/shared/Logic/`, tanpa API Roblox dan tanpa `require`, sehingga bisa diuji dengan Lune di luar Studio. Service server yang tipis (`src/server/Services/`) menyambungkan modul-modul itu ke instance Roblox (tag CollectionService, RemoteEvent, DataStore). Geometri map dibuat sekali oleh `MapBuilder` dari command bar Studio, lalu disimpan di file place. Rojo hanya mengelola kode dan tidak menyentuh Workspace.

**Tech Stack:** Luau (`--!strict`), Rojo 7.x, Lune 0.11.x (test runner), Roblox Studio. Selene/StyLua bersifat opsional.

**Spec:** `docs/superpowers/specs/2026-12-20-ael-money-run-design.md`

## Global Constraints

- Semua teks yang dilihat pemain berbahasa **Indonesia**.
- Maks. **30 pemain** per server (diatur di Game Settings saat publish, dicatat di `Config.MAX_PLAYERS`).
- Lobby: jeda **30 detik**, mulai otomatis bila **≥ 2 pemain** (hanya saat Mode Lomba OFF). Hitung mundur **3-2-1**. Balapan maks. **8 menit (480 detik)**. Layar hasil **15 detik**.
- Gerbang 1: koin **Rp10, Rp20, Rp50**, target **tepat Rp100**, lebih dari target berarti dompet kembali **0**.
- Gerbang 2: pilih opsi yang **lebih hemat** (harga per unit terendah). Salah berarti **penalti 5 detik** lalu soal baru. Bank soal **≥ 30**, diacak per pemain.
- Belum finis saat waktu habis berarti **"Tidak Finis"**. Waktu sama persis hingga milidetik berarti **peringkat sama**.
- Semua keputusan (koin, jawaban, checkpoint, finis, waktu) dibuat di **server**. Klien hanya menampilkan.
- Mode Lomba ON: tidak mulai otomatis, hanya admin yang menekan Mulai, dan pemain baru tidak ikut ronde berjalan. Ronde lomba dinomori 1, 2, 3, ...
- Palet: hijau uang, emas koin, putih kertas, biru navy, semuanya di `Config.PALETTE` agar mudah diganti branding AEL.
- Modul di `src/shared/Logic/` **tidak boleh** memakai global Roblox (`game`, `workspace`, `Instance`, `Vector3.new`, `task`) dan **tidak boleh** `require` apa pun.

## Review Focus

1. **Pemain keluar di tengah balapan:** bila semua pembalap tersisa keluar atau finis, balapan langsung berakhir ke layar hasil, tidak menunggu 8 menit. Pengujiannya di Task 5 (`racersRemaining = 0`).
2. **Sentuhan ganda pada garis finis atau checkpoint:** event `Touched` menyala berkali-kali, tetapi finis hanya tercatat sekali. Pengujiannya di Task 3 (`markFinished` idempoten).
3. **Admin menekan Mulai di waktu yang salah:** Mulai saat < 2 pemain atau saat balapan berjalan diabaikan tanpa error. Pengujiannya di Task 5.
4. **Spam jawaban:** jawaban saat penalti, saat tidak ada soal, atau dengan pilihan selain "A"/"B" diabaikan. Pengujiannya di Task 2.
5. **Pemain mati atau reset saat balapan:** muncul kembali di checkpoint terakhir, bukan di lobby, dan stopwatch tetap berjalan. Pengujiannya lewat playtest di Task 8.

---

## Struktur File

```
ael-money-run/
  default.project.json          # Rojo: shared→ReplicatedStorage.Shared, server→ServerScriptService.Server, client→StarterPlayer.StarterPlayerScripts.Client
  src/shared/Config.luau         # semua angka & palet & ADMIN_USER_IDS
  src/shared/Remotes.luau        # membuat/mengambil RemoteEvent
  src/shared/Logic/CoinWallet.luau
  src/shared/Logic/QuestionBank.luau     # data soal + formatRupiah + QuestionSession
  src/shared/Logic/CheckpointTracker.luau
  src/shared/Logic/MovementGuard.luau
  src/shared/Logic/Ranking.luau          # peringkat + formatTime + formatResultLine
  src/shared/Logic/RoundStateMachine.luau
  src/server/init.server.luau            # bootstrap service
  src/server/MapBuilder/init.luau        # build(): dipanggil dari command bar
  src/server/MapBuilder/{Lobby,ZoneKas,ZonePiutang,ZonePersediaan,Finish}.luau
  src/server/Services/{MapMotionService,RoundService,RaceService,GateService,LeaderboardService,AdminService}.luau
  src/client/init.client.luau
  src/client/UI/{Hud,QuestionPrompt,ResultsScreen,AdminPanel}.luau
  tests/run.luau                 # runner Lune
  tests/*.spec.luau
```

**Kontrak map (dibuat MapBuilder, dibaca service):** semua di `Workspace.Map`.
| Tag CollectionService | Atribut | Arti |
|---|---|---|
| `LobbySpawn` | — | tempat menunggu |
| `StartLine` | — | titik teleport start (satu Part lebar) |
| `StartGate` | — | dinding start, CanCollide dimatikan saat GO |
| `Checkpoint` | `Index: number` (1..3) | 1 = awal Kas, 2 = setelah Gerbang 1, 3 = setelah Gerbang 2 |
| `Coin` | `CoinId: string`, `Value: number` (10/20/50) | koin Gerbang 1 |
| `GatePad` | `GateId: "Gate1" \| "Gate2"` | pijakan pemicu gerbang |
| `GateExit` | `GateId` | titik teleport setelah lolos |
| `KillZone` | — | jatuh berarti kembali ke checkpoint |
| `MovingPlatform` | `Axis: "X"\|"Z"`, `Distance: number`, `Period: number` | platform bolak-balik |
| `Spinner` | `Speed: number` (derajat/detik) | platform berputar |
| `Conveyor` | `Speed: number` | conveyor belt |
| `Finish` | — | garis finis |
| `Podium` | `Place: number` (1..3) | podium hasil |
| `LeaderboardBoard` | — | papan SurfaceGui di lobby |

Checkpoint 2 hanya sah bila `Gate1` sudah dilewati, dan Checkpoint 3 hanya sah bila `Gate2` sudah dilewati.

---

## Fase 1: Logika murni (di sesi cloud, tanpa komputer panitia)

### Task 1: Scaffolding proyek, runner Lune, dan CoinWallet

**Files:**
- Create: `ael-money-run/default.project.json`, `ael-money-run/src/shared/Config.luau`, `ael-money-run/tests/run.luau`, `ael-money-run/src/shared/Logic/CoinWallet.luau`, `ael-money-run/tests/CoinWallet.spec.luau`, `ael-money-run/.gitignore`

**Interfaces:**
- Produces: `Config` (tabel konstanta di bawah). `CoinWallet.new(target: number): CoinWallet`, lalu `wallet:add(value: number): "collecting" | "exact" | "overflow"`, `wallet:total(): number`, `wallet:reset()`.
- Produces: format spec. Tiap `tests/X.spec.luau` me-`return` tabel `{ [string]: () -> () }`. `tests/run.luau` me-require semua `*.spec.luau` di folder `tests/` (pakai `@lune/fs`), menjalankan tiap fungsi dengan `pcall`, mencetak `PASS`/`FAIL nama: pesan`, lalu keluar dengan kode 1 bila ada yang gagal (`@lune/process`).

- [ ] **Step 1: Pasang Lune di sesi cloud**

Run: `cargo install lune --locked --version 0.11.2` (unduhan dari github.com diblokir di sesi ini, sedangkan crates.io bisa diakses)
Expected: `lune --version` menampilkan `lune 0.11.2`.

- [ ] **Step 2: Buat proyek & git**

`git init` di `/home/user/ael-money-run`. `default.project.json` memetakan `src/shared` ke `ReplicatedStorage.Shared`, `src/server` ke `ServerScriptService.Server`, dan `src/client` ke `StarterPlayer.StarterPlayerScripts.Client`. Workspace tidak dipetakan.

`Config.luau` berisi:
```
MAX_PLAYERS = 30, MIN_PLAYERS_AUTOSTART = 2, INTERMISSION_SECONDS = 30,
COUNTDOWN_SECONDS = 3, RACE_MAX_SECONDS = 480, RESULTS_SECONDS = 15,
COIN_TARGET = 100, COIN_VALUES = {10, 20, 50}, WRONG_ANSWER_PENALTY_SECONDS = 5,
MAX_HORIZONTAL_SPEED = 40, MOVEMENT_CHECK_INTERVAL = 0.5,
ADMIN_USER_IDS = {} -- diisi panitia,
LEADERBOARD_STORE = "AEL_BestTime_v1", LEADERBOARD_SIZE = 10,
PALETTE = { Money = Color3.fromRGB(46,160,67), Gold = Color3.fromRGB(240,190,40),
            Paper = Color3.fromRGB(245,245,240), Navy = Color3.fromRGB(20,40,90) }
```
(`Config` dipakai service Roblox, jadi boleh memakai `Color3`. Modul Logic menerima nilai lewat parameter, tidak me-require Config.)

- [ ] **Step 3: Tulis test yang gagal** `tests/CoinWallet.spec.luau`

```lua
local CoinWallet = require("../src/shared/Logic/CoinWallet")
return {
  ["mencapai tepat target"] = function()
    local w = CoinWallet.new(100)
    assert(w:add(50) == "collecting"); assert(w:add(20) == "collecting")
    assert(w:add(20) == "collecting"); assert(w:add(10) == "exact"); assert(w:total() == 100)
  end,
  ["melebihi target mengosongkan dompet"] = function()
    local w = CoinWallet.new(100)
    w:add(50); w:add(20); w:add(20)
    assert(w:add(20) == "overflow"); assert(w:total() == 0)
  end,
  ["reset"] = function()
    local w = CoinWallet.new(100); w:add(50); w:reset(); assert(w:total() == 0)
  end,
}
```

- [ ] **Step 4: Jalankan, pastikan gagal**

Run: `cd /home/user/ael-money-run && lune run tests/run`
Expected: FAIL (modul CoinWallet belum ada).

- [ ] **Step 5: Implementasi `CoinWallet`** (`--!strict`, metatable class).

- [ ] **Step 6: Jalankan, pastikan lulus**

Run: `lune run tests/run`. Expected: 3 PASS, exit code 0.

- [ ] **Step 7: Commit** `feat: scaffolding proyek, runner Lune, CoinWallet`

### Task 2: QuestionBank & QuestionSession (Gerbang 2)

**Files:**
- Create: `src/shared/Logic/QuestionBank.luau`, `tests/QuestionBank.spec.luau`

**Interfaces:**
- Produces:
  - `type Offer = { label: string, qty: number, price: number }` (label misalnya `"roti"`)
  - `type Question = { id: number, a: Offer, b: Offer }`, dengan `QuestionBank.correctChoice(q): "A" | "B"` (harga per unit lebih rendah)
  - `QuestionBank.QUESTIONS: { Question }` (≥ 30 soal)
  - `QuestionBank.formatRupiah(n: number): string`
  - `QuestionBank.offerText(o: Offer): string` mengembalikan `"<qty> <label> <formatRupiah(price)>"`
  - `QuestionBank.newSession(questions: {Question}, penaltySeconds: number, random: () -> number): Session`, dengan `random()` mengembalikan [0,1). Method: `session:next(now: number): Question` (soal acak, tidak sama dengan soal sebelumnya), `session:current(): Question?`, `session:answer(choice: string, now: number): "correct" | "wrong" | "ignored"`, `session:penaltyUntil(): number`.

- [ ] **Step 1: Tulis test yang gagal**, berisi:
  - `formatRupiah(6000) == "Rp6.000"`, `formatRupiah(500) == "Rp500"`, `formatRupiah(1250000) == "Rp1.250.000"`
  - `offerText({label="roti", qty=3, price=6000}) == "3 roti Rp6.000"`
  - `#QUESTIONS >= 30`; setiap soal: harga per unit A ≠ B, qty > 0, id unik
  - `correctChoice({a={label="roti",qty=3,price=6000}, b={label="roti",qty=5,price=9000}}) == "B"`
  - sesi: setelah `next(0)`, jawaban benar mengembalikan `"correct"` dan `current() == nil`
  - sesi: jawaban salah pada t=10 mengembalikan `"wrong"` dan `penaltyUntil() == 15`. Jawaban apa pun pada t=12 mengembalikan `"ignored"`. `next(16)` memberi soal baru dengan id ≠ id sebelumnya (pakai `random` deterministik)
  - sesi: `answer("C", 0)` dan `answer("A", 0)` tanpa `next()` mengembalikan `"ignored"`

- [ ] **Step 2: Jalankan, pastikan gagal.** `lune run tests/run` harus FAIL.
- [ ] **Step 3: Implementasi.** Tulis 30 soal yang realistis dalam bahasa Indonesia (roti, susu, telur, pulpen, buku tulis, air mineral, mi instan, sabun, beras, kopi, dan seterusnya, dengan harga rupiah wajar). Selisih harga per unit harus jelas, minimal 5%.
- [ ] **Step 4: Jalankan, pastikan lulus.**
- [ ] **Step 5: Commit** `feat: bank soal & sesi Gerbang 2`

### Task 3: CheckpointTracker & MovementGuard

**Files:**
- Create: `src/shared/Logic/CheckpointTracker.luau`, `src/shared/Logic/MovementGuard.luau`, `tests/CheckpointTracker.spec.luau`, `tests/MovementGuard.spec.luau`

**Interfaces:**
- Produces: `CheckpointTracker.new(total: number, requiredGate: { [number]: string }): Tracker`. Method:
  - `:passGate(id: string)`
  - `:reach(index: number): boolean`, bernilai true hanya bila `index == last+1` dan gate yang disyaratkan sudah dilewati; indeks lebih kecil atau sama tidak mengubah apa pun
  - `:lastIndex(): number` (0 di awal), `:hasPassedGate(id): boolean`, `:canFinish(): boolean` (`lastIndex == total`)
  - `:markFinished(ms: number): boolean`, bernilai false bila belum `canFinish` atau sudah pernah finis
  - `:finishMs(): number?`
- Produces: `MovementGuard.isSuspicious(prev: {X:number,Y:number,Z:number}, curr: {X:number,Y:number,Z:number}, dt: number, maxHorizontalSpeed: number): boolean`. Hanya jarak horizontal (X,Z) yang dihitung, sehingga jatuh vertikal tidak pernah dianggap curang.

- [ ] **Step 1: Tulis test yang gagal**, berisi:
  - `new(3, {[2]="Gate1",[3]="Gate2"})`: `reach(2)` dari awal mengembalikan false, `reach(1)` true, `reach(2)` tanpa Gate1 false, `passGate("Gate1")` lalu `reach(2)` true, `reach(1)` lagi false dengan `lastIndex()==2`
  - `markFinished(1000)` sebelum `canFinish` mengembalikan false. Setelah CP3 (dengan Gate2), `markFinished(83500)` true, `markFinished(90000)` false, dan `finishMs()==83500`
  - MovementGuard: (0,0,0)→(10,0,0) dt 0.5 max 40 hasilnya false; (0,0,0)→(30,0,0) dt 0.5 hasilnya true; (0,100,0)→(0,0,0) dt 0.5 hasilnya false; dt 0 hasilnya false (tidak membagi dengan nol)
- [ ] **Step 2: Jalankan, pastikan gagal.**
- [ ] **Step 3: Implementasi keduanya.**
- [ ] **Step 4: Jalankan, pastikan lulus.**
- [ ] **Step 5: Commit** `feat: checkpoint tracker & movement guard`

### Task 4: Ranking & format hasil

**Files:**
- Create: `src/shared/Logic/Ranking.luau`, `tests/Ranking.spec.luau`

**Interfaces:**
- Produces:
  - `type Entry = { userId: number, username: string, displayName: string, finishMs: number? }`
  - `type Ranked = Entry & { rank: number? }`
  - `Ranking.rank(entries: {Entry}): {Ranked}` mengurutkan finisher berdasarkan `finishMs` naik dengan peringkat kompetisi standar (1,1,3), lalu DNF di akhir dengan `rank=nil` (diurutkan berdasarkan displayName)
  - `Ranking.formatTime(ms: number): string` dengan format `"mm:ss.mmm"`
  - `Ranking.formatResultLine(r: Ranked): string`, contohnya `"1. Budi (@budi123) — 02:15.340"` atau `"-. Sari (@sari_x) — Tidak Finis"`

- [ ] **Step 1: Tulis test yang gagal**, berisi:
  - `formatTime(135340) == "02:15.340"`, `formatTime(0) == "00:00.000"`, `formatTime(480000) == "08:00.000"`
  - waktu 5000, 3000, 3000, nil menghasilkan rank 1,1,3,nil dalam urutan 3000,3000,5000,DNF
  - `formatResultLine` untuk kedua contoh di atas, persis sama karakter demi karakter (tanda pisahnya em dash `—`)
  - daftar kosong menghasilkan `{}`
- [ ] **Step 2: Jalankan, pastikan gagal.**
- [ ] **Step 3: Implementasi.**
- [ ] **Step 4: Jalankan, pastikan lulus.**
- [ ] **Step 5: Commit** `feat: peringkat & format hasil`

### Task 5: RoundStateMachine

**Files:**
- Create: `src/shared/Logic/RoundStateMachine.luau`, `tests/RoundStateMachine.spec.luau`

**Interfaces:**
- Produces:
  - `type Phase = "Lobby" | "Starting" | "Racing" | "Results"`
  - `type Settings = { minPlayers: number, intermission: number, countdown: number, raceMax: number, results: number }`
  - `type State = { phase: Phase, phaseStartedAt: number, roundNumber: number, competitionMode: boolean, locked: boolean }`
  - `type Event = { kind: "Tick", now: number, waitingCount: number, racersRemaining: number } | { kind: "AdminStart", now: number, waitingCount: number } | { kind: "AdminCancel", now: number } | { kind: "SetCompetitionMode", on: boolean } | { kind: "SetLocked", on: boolean }`
  - `RoundStateMachine.initial(now: number): State` dengan Lobby, roundNumber 0, mode OFF
  - `RoundStateMachine.step(s: State, e: Event, cfg: Settings): State` adalah fungsi murni yang mengembalikan state baru (tabel baru bila berubah)

Aturan transisi:
- Lobby dan mode OFF: Tick dengan `waitingCount >= minPlayers` dan `now - phaseStartedAt >= intermission` masuk ke Starting. Bila `waitingCount < minPlayers`, `phaseStartedAt` direset ke `now` sehingga jeda dihitung ulang.
- Lobby dan mode ON: Tick tidak pernah memulai. AdminStart dengan `waitingCount >= minPlayers` masuk ke Starting.
- Lobby dan mode OFF: AdminStart juga diperbolehkan dengan syarat yang sama.
- Saat masuk Starting, `roundNumber += 1`.
- Starting: `now - phaseStartedAt >= countdown` masuk ke Racing.
- Racing: `racersRemaining == 0` atau `now - phaseStartedAt >= raceMax` masuk ke Results.
- Results: `now - phaseStartedAt >= results` kembali ke Lobby.
- AdminCancel saat Starting atau Racing langsung kembali ke Lobby (`roundNumber` tidak berubah). Di fase lain diabaikan.
- AdminStart di luar Lobby diabaikan.

- [ ] **Step 1: Tulis test yang gagal**, satu test untuk tiap aturan di atas, ditambah:
  - mode ON dengan 10 pemain dan Tick pada t=1000 tetap Lobby
  - AdminStart dengan `waitingCount = 1` tetap Lobby
  - AdminStart saat Racing tidak mengubah state
  - `racersRemaining = 0` pada t=Racing+5 masuk ke Results
  - dua ronde berturut-turut menghasilkan `roundNumber == 2`
- [ ] **Step 2: Jalankan, pastikan gagal.**
- [ ] **Step 3: Implementasi.**
- [ ] **Step 4: Jalankan, pastikan lulus.** Seluruh suite harus hijau.
- [ ] **Step 5: Commit** `feat: mesin state ronde`

---

## Fase 2: Integrasi Roblox (di komputer panitia lewat Remote Control)

### Task 6: Sambungkan komputer panitia & sinkron Rojo

**Prasyarat dari panitia:** Claude Desktop terbuka di komputer yang ada Roblox Studio-nya, dengan Remote Control aktif (Settings → Claude Code → Remote Control) dan satu folder kerja kosong, misalnya `AEL-Money-Run`.

- [ ] **Step 1:** `list_computer_folders`, lalu `request_computer_folder` untuk folder tersebut.
- [ ] **Step 2:** Cek OS (`uname` atau `ver`). Pasang Rokit (installer resmi rokit), lalu `rokit add rojo-rbx/rojo@7` dan `rokit add lune-org/lune@0.11.2` di folder proyek.
Expected: `rojo --version` dan `lune --version` berjalan di komputer panitia.
- [ ] **Step 3:** Salin seluruh isi `/home/user/ael-money-run` (kecuali `.git`) ke folder panitia dengan tool Write memakai `_host`. Mulai dari sini, **folder panitia menjadi satu-satunya sumber kode**, dan semua edit berikutnya dilakukan di sana.
- [ ] **Step 4:** `lune run tests/run` di komputer panitia. Expected: semua PASS.
- [ ] **Step 5:** Jalankan `rojo serve` di latar belakang. Minta panitia membuka place baru di Studio, memasang plugin Rojo (dari Creator Store atau `rojo plugin install`), lalu menekan **Connect**.
Expected: `ReplicatedStorage.Shared.Logic.CoinWallet` muncul di Explorer Studio.
- [ ] **Step 6:** Bila panitia memakai git, commit `chore: proyek tersinkron ke Studio`. Bila tidak, lewati.

### Task 7: MapBuilder & MapMotionService

**Files:**
- Create: `src/server/MapBuilder/init.luau` dan modul zona (lihat Struktur File), `src/server/Services/MapMotionService.luau`

**Interfaces:**
- Consumes: `Config.PALETTE`, kontrak tag dan atribut di atas.
- Produces: `MapBuilder.build(): Folder` menghapus `Workspace.Map` lama lalu membangun ulang. `MapBuilder.validate(map: Folder): {string}` mengembalikan daftar masalah (kosong berarti valid). `MapMotionService.start()` menggerakkan `MovingPlatform`, `Spinner`, dan `Conveyor` (`AssemblyLinearVelocity` untuk conveyor, TweenService atau `PrismaticConstraint`/`HingeConstraint` untuk platform agar pemain ikut terbawa).

`validate` memeriksa: tepat 1 `StartLine`, `StartGate`, `Finish`, dan `LobbySpawn`; Checkpoint dengan Index 1, 2, 3 masing-masing tepat satu; `GatePad` dan `GateExit` untuk Gate1 dan Gate2; koin Gate1 bisa membentuk tepat 100 dengan **minimal 3 kombinasi berbeda** dan ada **minimal 12 koin**; `Podium` 1–3; 1 `LeaderboardBoard`; setiap `CoinId` unik.

Tata letak (keputusan untuk pembangun, disetel bersama panitia):
- Lobby: 120×120 stud, teks 3D "AEL 2027".
- Zona Kas: ±150 stud, tumpukan koin dan uang kertas sebagai lompatan mudah.
- Zona Piutang: ±200 stud, platform nota bergerak dan berputar.
- Zona Persediaan: ±200 stud, labirin rak, kardus, dan conveyor.
- Finish: timbangan raksasa dan podium.
- Lebar jalur ≥ 24 stud di 30 stud pertama setelah start. `KillZone` berupa lantai lebar di bawah seluruh jalur.

- [ ] **Step 1:** Tulis `validate` lebih dulu. Panitia menjalankan `print(require(game.ServerScriptService.Server.MapBuilder).validate(workspace:FindFirstChild("Map") or Instance.new("Folder")))` di command bar. Expected: daftar masalah tidak kosong (map belum ada).
- [ ] **Step 2:** Implementasi `build` per zona.
- [ ] **Step 3:** Command bar: `local M = require(game.ServerScriptService.Server.MapBuilder); print(M.validate(M.build()))`. Expected: `{}`.
- [ ] **Step 4:** Implementasi `MapMotionService` dan panggil dari `init.server.luau`. Panitia menekan **Play** dan berjalan sendiri di sepanjang jalur. Expected: platform bergerak dan membawa pemain, conveyor mendorong pemain, dan semua lompatan bisa dilewati. Kumpulkan masukan panitia soal tingkat kesulitan, lalu setel.
- [ ] **Step 5:** Panitia menyimpan place (File → Save to File). Commit `feat: map builder & gerak platform`.

### Task 8: Remotes, RoundService, RaceService, HUD

**Files:**
- Create: `src/shared/Remotes.luau`, `src/server/Services/RoundService.luau`, `src/server/Services/RaceService.luau`, `src/client/init.client.luau`, `src/client/UI/Hud.luau`
- Modify: `src/server/init.server.luau`

**Interfaces:**
- Consumes: `RoundStateMachine`, `CheckpointTracker`, `MovementGuard`, `Ranking`, `Config`, tag map.
- Produces:
  - `Remotes.get(name: string): RemoteEvent`. Nama remote: `RoundState`, `RaceStarted`, `PlayerFinished`, `Results`, `WalletChanged`, `CoinCollected`, `WalletReset`, `ShowQuestion`, `SubmitAnswer`, `Penalty`, `GatePassed`, `AdminCommand`, `AdminResults`. Server membuatnya di `ReplicatedStorage.Remotes`, sedangkan klien memakai `WaitForChild`.
  - `RoundState` membawa payload `{ phase, roundNumber, competitionMode, phaseEndsAt: number? }` dengan waktu dari `workspace:GetServerTimeNow()`.
  - `RaceService.beginRace(players: {Player}, goAt: number)`, `RaceService.endRace(): {Ranking.Entry}`, `RaceService.racersRemaining(): number`, `RaceService.trackerFor(p: Player): Tracker?`, `RaceService.teleportTo(p: Player, cf: CFrame)`.
  - `RoundService.handleAdmin(kind: string, on: boolean?)` (dipanggil AdminService), `RoundService.onResults: BindableEvent` (payload `{ roundNumber, competitionMode, ranked: {Ranked} }`).

Perilaku:
- Loop `RoundService` berjalan setiap 0.25 detik dan mengirim event `Tick` ke mesin state. Pada setiap perubahan fase, kirim `RoundState` ke semua pemain.
- Saat masuk Starting, semua pemain di lobby diteleportasi ke `StartLine` (posisi disebar di sepanjang Part) dan `StartGate` ditutup.
- Saat masuk Racing, `StartGate.CanCollide=false` dan transparan, lalu `beginRace` dipanggil.
- Saat masuk Results, `endRace`, lalu `Ranking.rank`, kirim `Results`, dan tempatkan 3 teratas di `Podium`.
- Saat kembali ke Lobby, semua pemain diteleportasi ke `LobbySpawn`.
- Pemain yang bergabung saat Starting atau Racing tetap di lobby.
- `RaceService` memasang handler `Touched` pada Checkpoint, Finish, dan KillZone, dan hanya memproses pembalap aktif. Saat `CharacterAdded` di tengah balapan, pemain muncul di checkpoint terakhir (atau `StartLine` bila 0). Pemeriksaan `MovementGuard` berjalan setiap `MOVEMENT_CHECK_INTERVAL`, dan bila terdeteksi, pemain diteleportasi ke checkpoint terakhir. Teleport dari server mengatur posisi referensi baru agar tidak dianggap curang.
- Waktu finis dihitung `math.floor((GetServerTimeNow() - goAt) * 1000)`.
- `PlayerRemoving` menghapus tracker.
- HUD menampilkan fase, hitung mundur, stopwatch (dihitung klien dari `goAt` yang dikirim di `RaceStarted`), dan "Ronde N".

- [ ] **Step 1:** Implementasi `Remotes`, `RaceService`, dan `RoundService`. Untuk uji cepat, `Config.INTERMISSION_SECONDS` boleh disetel ke 5 selama tes lalu dikembalikan ke 30.
- [ ] **Step 2:** Playtest di Studio lewat **Test → Local Server, 2 pemain**. Expected:
  - hitung mundur 3-2-1 lalu gerbang start terbuka
  - stopwatch berjalan
  - jatuh membuat pemain kembali ke checkpoint terakhir
  - reset karakter (Esc → Reset) membuat pemain muncul di checkpoint terakhir dan stopwatch tetap berjalan (Review Focus 5)
  - menyentuh finis tanpa melewati checkpoint tidak menghasilkan finis
  - satu pemain keluar dan pemain lain finis membuat hasil langsung tampil (Review Focus 1)
  - podium terisi
- [ ] **Step 3:** Kembalikan intermission ke 30. Jalankan `lune run tests/run` (harus tetap hijau). Commit `feat: alur ronde, checkpoint, HUD`.

### Task 9: GateService (koin & soal) + UI soal

**Files:**
- Create: `src/server/Services/GateService.luau`, `src/client/UI/QuestionPrompt.luau`
- Modify: `src/client/UI/Hud.luau` (tampilan dompet), `src/server/init.server.luau`

**Interfaces:**
- Consumes: `CoinWallet`, `QuestionBank`, `RaceService.trackerFor`, `RaceService.teleportTo`, remotes `WalletChanged`, `CoinCollected`, `WalletReset`, `ShowQuestion`, `SubmitAnswer`, `Penalty`, `GatePassed`.
- Produces: `GateService.beginRace(players: {Player})` dan `GateService.endRace()`, dipanggil `RoundService` bersamaan dengan RaceService.

Perilaku:
- `Coin.Touched`: bila pemain adalah pembalap aktif, belum mengambil `CoinId` itu, dan belum lolos Gate1, jalankan `wallet:add(Value)`. Kirim `CoinCollected(coinId)` agar klien menyembunyikan koin secara lokal, lalu `WalletChanged(total)`. Bila hasilnya `"overflow"`, kosongkan himpunan koin yang sudah diambil dan kirim `WalletReset` agar klien menampilkan semua koin lagi dengan pesan "Lebih dari Rp100! Dompet dikosongkan, kumpulkan lagi."
- `GatePad` Gate1: bila `wallet:total() == COIN_TARGET`, jalankan `tracker:passGate("Gate1")`, teleport ke `GateExit`, lalu `GatePassed`. Bila belum, tampilkan pesan "Kumpulkan koin sampai tepat Rp100".
- `GatePad` Gate2: bila belum ada soal aktif dan tidak sedang penalti, jalankan `session:next(now)` lalu `ShowQuestion({ id, a = offerText(a), b = offerText(b) })`. Kunci jawaban tidak pernah dikirim ke klien.
- `SubmitAnswer(choice)`: hasil `"correct"` berarti `passGate("Gate2")`, teleport, lalu `GatePassed`. Hasil `"wrong"` berarti `Penalty(penaltyUntil)`, pemain dibekukan (`WalkSpeed=0`, `JumpPower=0`) selama 5 detik, lalu soal baru otomatis dikirim. Hasil `"ignored"` tidak melakukan apa-apa. Jawaban dengan tipe selain string diabaikan.
- UI soal: judul "Mana yang lebih hemat?", dua tombol besar A/B yang bisa disentuh di HP, dan hitung mundur penalti.

- [ ] **Step 1:** Implementasi.
- [ ] **Step 2:** Playtest dengan 2 pemain. Expected:
  - koin yang diambil pemain 1 tetap terlihat dan bisa diambil pemain 2
  - total melebihi Rp100 mengosongkan dompet dan memunculkan koin lagi
  - gerbang tidak bisa ditembus sebelum syarat terpenuhi
  - jawaban salah membekukan pemain 5 detik lalu memunculkan soal lain
  - menekan tombol berkali-kali saat penalti tidak berpengaruh (Review Focus 4)
  - finis hanya sah bila kedua gerbang sudah dilewati
- [ ] **Step 3:** `lune run tests/run` hijau. Commit `feat: gerbang koin & soal hemat`.

### Task 10: Hasil, papan skor, Mode Lomba & panel admin

**Files:**
- Create: `src/server/Services/LeaderboardService.luau`, `src/server/Services/AdminService.luau`, `src/client/UI/ResultsScreen.luau`, `src/client/UI/AdminPanel.luau`
- Modify: `src/server/init.server.luau`, `src/client/init.client.luau`

**Interfaces:**
- Consumes: `RoundService.onResults`, `RoundService.handleAdmin`, `Ranking.formatResultLine`, `Config.ADMIN_USER_IDS`, `Config.LEADERBOARD_STORE`, `Config.LEADERBOARD_SIZE`.
- Produces: `AdminService.isAdmin(p: Player): boolean`, `LeaderboardService.submit(userId: number, ms: number)`.

Perilaku:
- `ResultsScreen` muncul untuk semua pemain selama 15 detik dan menampilkan baris-baris `formatResultLine`.
- `LeaderboardService`: `OrderedDataStore` dengan key `tostring(userId)` dan value `ms`. Disimpan hanya bila lebih cepat dari rekor lama (`UpdateAsync`). Papan di lobby diperbarui tiap 60 detik dengan 10 teratas secara naik (nama diambil dari `Players:GetNameFromUserIdAsync`, di-cache). Semua panggilan DataStore dibungkus `pcall`. Bila DataStore gagal, papan menampilkan "Papan skor sedang tidak tersedia" dan game tetap berjalan.
- `AdminService`: `AdminCommand(kind, on?)` hanya diterima dari pemain yang `isAdmin`. `kind` harus salah satu dari `"Start"`, `"Cancel"`, `"SetCompetitionMode"`, `"SetLocked"`, dan `on` harus boolean untuk dua jenis terakhir. Selain itu diabaikan. Setelah setiap ronde, kirim `AdminResults({ roundNumber, competitionMode, lines: {string} })` hanya ke admin. Bila `locked` aktif, pemain yang baru bergabung tetap di lobby walaupun state machine sudah mengizinkan.
- `AdminPanel` hanya muncul bagi admin. Isinya tombol Mode Lomba ON/OFF, Mulai, Batalkan, Kunci server, serta daftar hasil ronde terakhir dalam TextBox yang bisa diseleksi dan disalin, dengan judul "Hasil Ronde N (Lomba)".

- [ ] **Step 1:** Implementasi. Masukkan UserId panitia ke `Config.ADMIN_USER_IDS`.
- [ ] **Step 2:** Aktifkan Game Settings → Security → **Enable Studio Access to API Services** (perlu place yang sudah dipublikasikan, sehingga panitia melakukan publish pertama di sini).
- [ ] **Step 3:** Playtest dengan 3 pemain (Player1 dijadikan admin lewat UserId uji `-1` di Studio). Expected:
  - Mode Lomba ON membuat ronde tidak mulai sendiri walau ada 3 pemain
  - Mulai dengan 1 pemain diabaikan (Review Focus 3)
  - Mulai saat balapan berjalan diabaikan
  - Batalkan mengembalikan semua pemain ke lobby
  - hasil diberi nomor "Ronde 1", "Ronde 2"
  - pemain non-admin tidak melihat panel, dan pemanggilan `AdminCommand` lewat command bar sisi klien diabaikan
  - papan rekor terisi setelah finis
- [ ] **Step 4:** `lune run tests/run` hijau. Commit `feat: hasil, papan skor, mode lomba`.

### Task 11: Uji akhir bersama panitia & publish

- [ ] **Step 1:** Game Settings: Max Players **30**, genre Obby, nama "AEL Money Run", aktifkan perangkat Computer, Phone, dan Tablet.
- [ ] **Step 2:** Playtest **Test → Local Server, 4 pemain** dari awal sampai akhir dengan Mode Lomba ON lalu OFF. Uji juga dengan emulator perangkat HP di Studio untuk memastikan tombol soal dan HUD terbaca.
- [ ] **Step 3:** Review kode keamanan dan performa dengan agent `roblox-dev:roblox-reviewer` pada `src/`. Perbaiki temuan.
- [ ] **Step 4:** Panitia melakukan **File → Publish to Roblox**. Uji server privat dengan 2 akun nyata.
- [ ] **Step 5:** Commit `chore: siap rilis`. Serahkan ke panitia daftar cara mengganti palet dan branding (`Config.PALETTE`), menambah admin (`Config.ADMIN_USER_IDS`), dan menambah soal (`QuestionBank.QUESTIONS`).
