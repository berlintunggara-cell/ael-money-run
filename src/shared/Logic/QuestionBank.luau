--!strict
-- Gerbang 2 "Mana yang lebih hemat?": bank soal + sesi soal per pemain.
-- Murni: tanpa API Roblox, tanpa require. Kunci jawaban tidak pernah dikirim ke klien.

export type Offer = { label: string, qty: number, price: number }
export type Question = { id: number, a: Offer, b: Offer }
export type Choice = "A" | "B"
export type AnswerResult = "correct" | "wrong" | "ignored"

local QuestionBank = {}

local function o(qty: number, label: string, price: number): Offer
	return { label = label, qty = qty, price = price }
end

-- Setiap soal: harga per unit A dan B berbeda minimal 5%.
local DATA: { { Offer } } = {
	{ o(3, "roti", 6000), o(5, "roti", 9000) },
	{ o(2, "susu kotak", 9000), o(6, "susu kotak", 24000) },
	{ o(10, "telur", 22000), o(6, "telur", 15000) },
	{ o(3, "pulpen", 7500), o(12, "pulpen", 24000) },
	{ o(5, "buku tulis", 20000), o(10, "buku tulis", 35000) },
	{ o(1, "botol air mineral", 4000), o(6, "botol air mineral", 18000) },
	{ o(5, "bungkus mi instan", 15000), o(1, "bungkus mi instan", 3500) },
	{ o(3, "sabun batang", 12000), o(1, "sabun batang", 4500) },
	{ o(5, "kg beras", 70000), o(1, "kg beras", 16000) },
	{ o(10, "sachet kopi", 15000), o(4, "sachet kopi", 7000) },
	{ o(2, "pensil", 6000), o(12, "pensil", 30000) },
	{ o(20, "permen", 10000), o(50, "permen", 20000) },
	{ o(1, "apel", 6000), o(4, "apel", 20000) },
	{ o(10, "jeruk", 25000), o(3, "jeruk", 9000) },
	{ o(6, "pisang", 15000), o(12, "pisang", 24000) },
	{ o(2, "pak tisu", 18000), o(5, "pak tisu", 40000) },
	{ o(10, "sachet sampo", 12000), o(6, "sachet sampo", 9000) },
	{ o(1, "kaleng sarden", 11000), o(3, "kaleng sarden", 30000) },
	{ o(2, "roti tawar", 30000), o(1, "roti tawar", 16000) },
	{ o(3, "gelas teh", 9000), o(5, "gelas teh", 12500) },
	{ o(12, "donat", 54000), o(6, "donat", 30000) },
	{ o(4, "baterai", 20000), o(2, "baterai", 12000) },
	{ o(5, "penghapus", 12500), o(3, "penghapus", 6000) },
	{ o(1, "kotak susu UHT", 6000), o(12, "kotak susu UHT", 60000) },
	{ o(3, "bungkus keripik", 24000), o(2, "bungkus keripik", 14000) },
	{ o(2, "liter minyak goreng", 36000), o(1, "liter minyak goreng", 20000) },
	{ o(1, "kg gula", 18000), o(2, "kg gula", 33000) },
	{ o(1, "es krim", 9000), o(4, "es krim", 32000) },
	{ o(3, "pasang kaus kaki", 45000), o(1, "pasang kaus kaki", 18000) },
	{ o(6, "spidol", 42000), o(2, "spidol", 16000) },
	{ o(50, "masker", 50000), o(10, "masker", 15000) },
	{ o(4, "bakpao", 20000), o(6, "bakpao", 27000) },
}

local QUESTIONS: { Question } = {}
for i, pair in DATA do
	table.insert(QUESTIONS, { id = i, a = pair[1], b = pair[2] })
end
QuestionBank.QUESTIONS = QUESTIONS

function QuestionBank.formatRupiah(n: number): string
	local digits = tostring(math.floor(n))
	local out = ""
	local count = 0
	for i = #digits, 1, -1 do
		if count > 0 and count % 3 == 0 then
			out = "." .. out
		end
		out = string.sub(digits, i, i) .. out
		count += 1
	end
	return "Rp" .. out
end

function QuestionBank.offerText(offer: Offer): string
	return `{offer.qty} {offer.label} {QuestionBank.formatRupiah(offer.price)}`
end

function QuestionBank.correctChoice(q: Question): Choice
	return if q.a.price / q.a.qty < q.b.price / q.b.qty then "A" else "B"
end

-- Sesi soal per pemain -------------------------------------------------------

local Session = {}
Session.__index = Session

export type Session = typeof(setmetatable(
	{} :: {
		_questions: { Question },
		_penalty: number,
		_random: () -> number,
		_current: Question?,
		_lastId: number?,
		_penaltyUntil: number,
	},
	Session
))

function QuestionBank.newSession(questions: { Question }, penaltySeconds: number, random: () -> number): Session
	assert(#questions > 0, "bank soal kosong")
	return setmetatable({
		_questions = questions,
		_penalty = penaltySeconds,
		_random = random,
		_current = nil,
		_lastId = nil,
		_penaltyUntil = -math.huge,
	}, Session)
end

-- Memberi soal acak baru (tidak sama dengan soal sebelumnya bila bank > 1 soal).
function Session.next(self: Session, _now: number): Question
	local n = #self._questions
	local index = math.clamp(math.floor(self._random() * n) + 1, 1, n)
	if n > 1 and self._questions[index].id == self._lastId then
		index = index % n + 1
	end
	local q = self._questions[index]
	self._current = q
	self._lastId = q.id
	return q
end

function Session.current(self: Session): Question?
	return self._current
end

function Session.penaltyUntil(self: Session): number
	return self._penaltyUntil
end

function Session.answer(self: Session, choice: string, now: number): AnswerResult
	local q = self._current
	if q == nil or now < self._penaltyUntil then
		return "ignored"
	end
	if typeof(choice) ~= "string" or (choice ~= "A" and choice ~= "B") then
		return "ignored"
	end
	self._current = nil
	if choice == QuestionBank.correctChoice(q) then
		return "correct"
	end
	self._penaltyUntil = now + self._penalty
	return "wrong"
end

return QuestionBank
