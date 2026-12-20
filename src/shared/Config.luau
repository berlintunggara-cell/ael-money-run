--!strict
-- Semua angka permainan AEL Money Run di satu tempat.
-- Ganti PALETTE dengan warna resmi AEL, dan isi ADMIN_USER_IDS dengan UserId panitia.

local Config = {
	MAX_PLAYERS = 30,
	MIN_PLAYERS_AUTOSTART = 2,
	INTERMISSION_SECONDS = 30,
	STUDIO_INTERMISSION_SECONDS = 5, -- hanya di Studio, agar playtest tidak menunggu 30 detik
	COUNTDOWN_SECONDS = 3,
	RACE_MAX_SECONDS = 480,
	RESULTS_SECONDS = 15,

	COIN_TARGET = 100,
	COIN_VALUES = { 10, 20, 50 },
	WRONG_ANSWER_PENALTY_SECONDS = 5,

	MAX_HORIZONTAL_SPEED = 40,
	MOVEMENT_CHECK_INTERVAL = 0.5,

	ADMIN_USER_IDS = {} :: { number }, -- diisi panitia, contoh: { 12345678 }
	-- Hanya berlaku di Studio: pemain uji Test → Local Server memakai UserId -1, -2, ...
	STUDIO_ADMIN_USER_IDS = { -1 } :: { number },

	LEADERBOARD_STORE = "AEL_BestTime_v1",
	LEADERBOARD_SIZE = 10,

	PALETTE = {
		Money = Color3.fromRGB(46, 160, 67),
		Gold = Color3.fromRGB(240, 190, 40),
		Paper = Color3.fromRGB(245, 245, 240),
		Navy = Color3.fromRGB(20, 40, 90),
		Cardboard = Color3.fromRGB(176, 128, 80), -- kardus gudang
		Danger = Color3.fromRGB(200, 50, 50), -- "Zona Rugi" di bawah jalur
	},
}

return Config
