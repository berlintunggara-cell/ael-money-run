local QuestionBank = require("../src/shared/Logic/QuestionBank")

local function unit(o): number
	return o.price / o.qty
end

-- random deterministik: berputar di daftar nilai
local function seq(values: { number })
	local i = 0
	return function(): number
		i = i % #values + 1
		return values[i]
	end
end

return {
	["formatRupiah memakai titik ribuan"] = function()
		assert(QuestionBank.formatRupiah(6000) == "Rp6.000", QuestionBank.formatRupiah(6000))
		assert(QuestionBank.formatRupiah(500) == "Rp500", QuestionBank.formatRupiah(500))
		assert(QuestionBank.formatRupiah(1250000) == "Rp1.250.000", QuestionBank.formatRupiah(1250000))
	end,
	["offerText"] = function()
		local t = QuestionBank.offerText({ label = "roti", qty = 3, price = 6000 })
		assert(t == "3 roti Rp6.000", t)
	end,
	["bank soal minimal 30 dan valid"] = function()
		local qs = QuestionBank.QUESTIONS
		assert(#qs >= 30, `jumlah soal {#qs}`)
		local ids = {}
		for _, q in qs do
			assert(not ids[q.id], `id ganda {q.id}`)
			ids[q.id] = true
			assert(q.a.qty > 0 and q.b.qty > 0, `qty soal {q.id}`)
			assert(q.a.price > 0 and q.b.price > 0, `harga soal {q.id}`)
			local ua, ub = unit(q.a), unit(q.b)
			assert(ua ~= ub, `harga per unit sama di soal {q.id}`)
			local lo, hi = math.min(ua, ub), math.max(ua, ub)
			assert((hi - lo) / hi >= 0.05, `selisih < 5% di soal {q.id}`)
		end
	end,
	["correctChoice memilih harga per unit terendah"] = function()
		local q = {
			id = 0,
			a = { label = "roti", qty = 3, price = 6000 },
			b = { label = "roti", qty = 5, price = 9000 },
		}
		assert(QuestionBank.correctChoice(q) == "B")
		local q2 = { id = 0, a = q.b, b = q.a }
		assert(QuestionBank.correctChoice(q2) == "A")
	end,
	["sesi: jawaban benar menutup soal"] = function()
		local s = QuestionBank.newSession(QuestionBank.QUESTIONS, 5, seq({ 0.1 }))
		local q = s:next(0)
		assert(s:current() == q)
		assert(s:answer(QuestionBank.correctChoice(q), 1) == "correct")
		assert(s:current() == nil)
	end,
	["sesi: jawaban salah memberi penalti 5 detik dan soal berikutnya berbeda"] = function()
		local s = QuestionBank.newSession(QuestionBank.QUESTIONS, 5, seq({ 0.1, 0.1, 0.5 }))
		local q = s:next(0)
		local wrong = if QuestionBank.correctChoice(q) == "A" then "B" else "A"
		assert(s:answer(wrong, 10) == "wrong")
		assert(s:penaltyUntil() == 15, `penaltyUntil {s:penaltyUntil()}`)
		assert(s:answer("A", 12) == "ignored", "jawaban saat penalti diabaikan")
		assert(s:answer("B", 12) == "ignored", "jawaban saat penalti diabaikan")
		local q2 = s:next(16)
		assert(q2.id ~= q.id, "soal baru harus berbeda")
	end,
	["sesi: jawaban tanpa soal atau pilihan tidak sah diabaikan"] = function()
		local s = QuestionBank.newSession(QuestionBank.QUESTIONS, 5, seq({ 0.3 }))
		assert(s:answer("A", 0) == "ignored", "tanpa soal")
		s:next(0)
		assert(s:answer("C", 0) == "ignored", "pilihan C")
		assert(s:answer(("x" :: any) :: string, 0) == "ignored", "pilihan x")
		assert(s:answer((42 :: any) :: string, 0) == "ignored", "bukan string")
		assert(s:current() ~= nil, "soal tetap aktif")
	end,
}
