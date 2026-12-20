# Serah-terima: AEL Money Run

Rencana: `docs/superpowers/plans/2026-12-20-ael-money-run.md`
Rancangan: `docs/superpowers/specs/2026-12-20-ael-money-run-design.md`

## Status (2026-12-20)

**Fase 1 selesai: Task 1–5.** Semua di `main`, `lune run tests/run` → 44 lulus, 0 gagal.

| Task | Hasil |
|---|---|
| 1 | Scaffolding Rojo, `Config.luau`, runner Lune, `CoinWallet` |
| 2 | `QuestionBank` (32 soal, jawaban A14/B18) + sesi soal |
| 3 | `CheckpointTracker`, `MovementGuard` |
| 4 | `Ranking` (peringkat seri, DNF, format hasil) |
| 5 | `RoundStateMachine` |

**Berikutnya: Task 6** (Fase 2), dikerjakan di sesi Claude Code **lokal** di komputer panitia
(Windows, DESKTOP-QCBABKF), bukan lewat Remote Control dari cloud.

## Keputusan yang sudah diambil (rulings)

- Skrip pembantu skill eksekusi tidak tersedia, sehingga progres dicatat manual (dulu di ledger
  `.superpowers/`, sekarang di file ini).
- Tes Task 2–5 ditulis lebih dulu dan terlihat gagal sebelum implementasi apa pun.
- Belum ada pemeriksa tipe Luau saat Fase 1, sehingga **kesalahan tipe `--!strict` baru akan
  terlihat di Studio** (Script Analysis) pada Task 6. Perbaiki sebelum lanjut.
- Repositori dibuat **publik** oleh penyelenggara. Isi `QuestionBank` (kunci jawaban) bisa
  dibaca siapa saja, jadi sarankan diubah ke Private sebelum lomba.
- Lune untuk sesi lokal: versi **0.11.2** (sama dengan yang dipakai di Fase 1).

## Penyesuaian Task 6 untuk sesi lokal

Rencana menulis Task 6 untuk Remote Control. Di sesi lokal:
- Step 1 (`list_computer_folders` / `request_computer_folder`): **lewati**.
- Step 3 (salin file lewat `_host`): **lewati**, karena repositori sudah di-clone di komputer ini.
- Step 2, 4, 5, 6 tetap: pasang Rokit + Rojo 7 + Lune 0.11.2, jalankan `lune run tests/run`,
  jalankan `rojo serve`, dan panitia menekan Connect di plugin Rojo pada Studio.
- Commit langsung ke `main` dan push (sesuai permintaan penyelenggara, tanpa pull request).
