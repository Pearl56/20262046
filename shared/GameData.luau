--!strict

local Constants = require(script.Parent.Constants)

export type ProvinceData = {
	id: string,
	nameTh: string,
	spawn: string,
	problemsTh: { string },
	flavorTh: string,
}

export type JobStartStats = {
	Money: number,
	Health: number,
}

export type JobData = {
	id: string,
	nameTh: string,
	descTh: string,
	weight: number,
	start: JobStartStats,
}

export type EndingType = "krub" | "ka" | "neutral"

export type Tier = "Good" | "Mid" | "Bad"

export type TeleportPayload = {
	v: number,
	province: string,
	job: string,
	cardId: string,
}

export type CardData = {
	id: string,
	jobId: string,
	nameTh: string,
	traitTh: string,
	voiceTag: string,
	ending: EndingType,
}

export type RoleUiText = {
	TitlePickCard: string,
	SubtitlePickCard: string,
	TitleResult: string,
	CardNumberFormat: string,
	CardBackHint: string,
	CardChosenBadge: string,
	ProvinceLabel: string,
	JobLabel: string,
	ProblemsHeader: string,
	StartButton: string,
	RerollButtonFormat: string,
}

export type NotebookUiText = {
	ProfileTitle: string,
	ProfileSubtitle: string,
	MedalsHeader: string,
	StampsHeader: string,
	StartSlotHint: string,
	ResumeSlotHint: string,
	EmptySlotText: string,
	CatalogTitle: string,
	CatalogProgressFormat: string,
	UnownedBadge: string,
	NextPageButton: string,
	PrevPageButton: string,
	UpcomingProvincesHeader: string,
	PageIndicatorFormat: string,
}

export type CardUiText = {
	Title: string,
	SubtitleFormat: string,
	TraitLabel: string,
	VoiceLabel: string,
	SelectedBadge: string,
	SelectHint: string,
	StartDisabledButton: string,
	StartAsButtonFormat: string,
	TeleportingTitle: string,
	TeleportingSubtitle: string,
	TeleportFailedMessage: string,
}

export type UiTextData = {
	Role: RoleUiText,
	Notebook: NotebookUiText,
	Card: CardUiText,
}

local VALID_ENDINGS: { [string]: boolean } = table.freeze({
	krub = true,
	ka = true,
	neutral = true,
})

local Provinces: { [string]: ProvinceData } = {
	Bangkok = {
		id = "Bangkok",
		nameTh = "กรุงเทพฯ",
		spawn = "Spawn_Bangkok",
		problemsTh = { "ฝุ่น PM2.5", "น้ำท่วม", "ขยะ", "ค่าครองชีพ" },
		flavorTh = "มหานครที่ไม่เคยหลับใหล ท่ามกลางตึกสูง รถติด และหมอกฝุ่นยามเช้า",
	},
	Korat = {
		id = "Korat",
		nameTh = "นครราชสีมา",
		spawn = "Spawn_Korat",
		problemsTh = { "ภัยแล้ง", "หนี้เกษตรกร" },
		flavorTh = "ประตูสู่อีสานที่ผืนดินกว้างใหญ่กำลังรอคอยสายฝนและความหวังใหม่",
	},
	ChiangRai = {
		id = "ChiangRai",
		nameTh = "เชียงราย",
		spawn = "Spawn_ChiangRai",
		problemsTh = { "หมอกควัน", "น้ำท่วมฉับพลัน" },
		flavorTh = "เมืองเหนือกลางหุบเขาและสายหมอก ที่ฤดูกาลเริ่มแปรปรวนกว่าที่เคย",
	},
	Phangnga = {
		id = "Phangnga",
		nameTh = "พังงา",
		spawn = "Spawn_Phangnga",
		problemsTh = { "ปะการังฟอกขาว", "น้ำทะเลสูงขึ้น" },
		flavorTh = "ชายฝั่งอันดามันน้ำใสที่ชุมชนและท้องทะเลกำลังเผชิญคลื่นความเปลี่ยนแปลง",
	},
}

local Jobs: { [string]: JobData } = {
	Rider = {
		id = "Rider",
		nameTh = "ไรเดอร์",
		descTh = "ส่งของฝ่าฝุ่นและน้ำท่วม ทุกนาทีมีค่า",
		weight = 1,
		start = { Money = 350, Health = 70 },
	},
	Journalist = {
		id = "Journalist",
		nameTh = "นักข่าว",
		descTh = "ขุดความจริงที่บางคนไม่อยากให้เปิดเผย",
		weight = 1,
		start = { Money = 350, Health = 85 },
	},
	Conservationist = {
		id = "Conservationist",
		nameTh = "นักอนุรักษ์",
		descTh = "ลงมือปกป้องธรรมชาติด้วยสองมือและทีมอาสา",
		weight = 1,
		start = { Money = 200, Health = 90 },
	},
	Farmer = {
		id = "Farmer",
		nameTh = "เกษตรกร",
		descTh = "พึ่งพาน้ำและอากาศโดยตรง ทุกการเปลี่ยนแปลงกระทบรายได้",
		weight = 1,
		start = { Money = 300, Health = 90 },
	},
	Doctor = {
		id = "Doctor",
		nameTh = "หมอ/พยาบาล",
		descTh = "เห็นผู้ป่วยจากมลพิษและภัยพิบัติเพิ่มขึ้นทุกวัน",
		weight = 1,
		start = { Money = 600, Health = 75 },
	},
	BusinessOwner = {
		id = "BusinessOwner",
		nameTh = "เจ้าของธุรกิจ",
		descTh = "กำไรหรือสิ่งแวดล้อม ทุกการตัดสินใจมีราคา",
		weight = 1,
		start = { Money = 1500, Health = 85 },
	},
}

local Cards: { [string]: CardData } = {
	RIDER_TON = {
		id = "RIDER_TON",
		jobId = "Rider",
		nameTh = "ต้น",
		traitTh = "ปากไว กวนๆ",
		voiceTag = "male_20s_playful",
		ending = "krub",
	},
	RIDER_NAMFON = {
		id = "RIDER_NAMFON",
		jobId = "Rider",
		nameTh = "น้ำฝน",
		traitTh = "ใจเย็น สุขุม",
		voiceTag = "female_20s_calm",
		ending = "ka",
	},
	RIDER_JE = {
		id = "RIDER_JE",
		jobId = "Rider",
		nameTh = "เจ",
		traitTh = "ขี้กังวลแต่ใจสู้",
		voiceTag = "neutral_alert",
		ending = "neutral",
	},
	JOURNALIST_PHUPHA = {
		id = "JOURNALIST_PHUPHA",
		jobId = "Journalist",
		nameTh = "ภูผา",
		traitTh = "กล้า ลุยก่อน",
		voiceTag = "male_30s_firm",
		ending = "krub",
	},
	JOURNALIST_PRAEW = {
		id = "JOURNALIST_PRAEW",
		jobId = "Journalist",
		nameTh = "แพรว",
		traitTh = "ละเอียด ช่างสังเกต",
		voiceTag = "female_30s_soft",
		ending = "ka",
	},
	JOURNALIST_GAN = {
		id = "JOURNALIST_GAN",
		jobId = "Journalist",
		nameTh = "กัน",
		traitTh = "สบายๆ คุยเก่ง",
		voiceTag = "neutral_relaxed",
		ending = "neutral",
	},
	CONSERVATIONIST_OAT = {
		id = "CONSERVATIONIST_OAT",
		jobId = "Conservationist",
		nameTh = "โอ๊ต",
		traitTh = "ลุยตรงไปตรงมา ใจซื่อ",
		voiceTag = "male_20s_loud",
		ending = "krub",
	},
	CONSERVATIONIST_THARA = {
		id = "CONSERVATIONIST_THARA",
		jobId = "Conservationist",
		nameTh = "ธารา",
		traitTh = "อ่อนโยน รักสัตว์",
		voiceTag = "female_30s_soft",
		ending = "ka",
	},
	CONSERVATIONIST_PLUEM = {
		id = "CONSERVATIONIST_PLUEM",
		jobId = "Conservationist",
		nameTh = "ปลื้ม",
		traitTh = "ร่าเริง มองโลกดี",
		voiceTag = "neutral_cheerful",
		ending = "neutral",
	},
}

local UiText: UiTextData = table.freeze({
	Role = table.freeze({
		TitlePickCard = "เลือกเปิดสแตมป์ชีวิต 1 ใน 3 ดวง",
		SubtitlePickCard = "แตะสแตมป์ 1 ดวงเพื่อเปิดดูจังหวัดและอาชีพสำหรับแปะลงสมุด",
		TitleResult = "สแตมป์ชีวิตของคุณคือ...",
		CardNumberFormat = "ดวงที่ %d",
		CardBackHint = "แตะเพื่อเปิด",
		CardChosenBadge = "สแตมป์ที่เลือก",
		ProvinceLabel = "จังหวัด",
		JobLabel = "อาชีพ",
		ProblemsHeader = "ปัญหาหลักของจังหวัด",
		StartButton = "เริ่ม",
		RerollButtonFormat = "สุ่มใหม่ (เหลือ %d)",
	}),
	Notebook = table.freeze({
		ProfileTitle = "โปรไฟล์ผู้เล่น",
		ProfileSubtitle = "บันทึกชีวิตคนไทย 2026–2046",
		MedalsHeader = "เหรียญตราสะสม",
		StampsHeader = "สมุดสะสมสแตมป์ (3×4)",
		StartSlotHint = "เริ่มเกม",
		ResumeSlotHint = "เปิดผลสุ่ม",
		EmptySlotText = "ว่าง",
		CatalogTitle = "สแตมป์ที่ยังไม่ได้ครอบครอง",
		CatalogProgressFormat = "สะสมแล้ว %d / %d ดวง",
		UnownedBadge = "ยังไม่ครอบครอง",
		NextPageButton = "ดูสแตมป์ทั้งหมด ›",
		PrevPageButton = "‹ หน้าหลัก",
		UpcomingProvincesHeader = "จังหวัดที่จะเปิดเร็วๆ นี้",
		PageIndicatorFormat = "หน้า %d / %d",
	}),
	Card = table.freeze({
		Title = "เลือกสแตมป์ตัวละครของคุณ",
		SubtitleFormat = "อาชีพ%s · จังหวัด%s — เลือกตัวละคร 1 ใน 3 เพื่อเริ่มเรื่องราว",
		TraitLabel = "นิสัย",
		VoiceLabel = "น้ำเสียง",
		SelectedBadge = "เลือกแล้ว",
		SelectHint = "แตะเพื่อเลือก",
		StartDisabledButton = "เลือกตัวละครก่อนเริ่มเกม",
		StartAsButtonFormat = "เริ่มเกมในฐานะ %s",
		TeleportingTitle = "กำลังสร้างโลกของคุณ...",
		TeleportingSubtitle = "กรุณารอสักครู่ ระบบกำลังเตรียมเมืองและเรื่องราวของคุณ",
		TeleportFailedMessage = "ไม่สามารถย้ายเข้าสู่โลกได้ในขณะนี้ กรุณาลองใหม่อีกครั้ง",
	}),
})

-- ป้ายน้ำเสียงภาษาไทยที่อ่านง่ายสำหรับแสดงบนสแตมป์ตัวละคร
local VoiceLabels: { [string]: string } = table.freeze({
	male_20s_playful = "เสียงชายวัยยี่สิบ ขี้เล่น",
	female_20s_calm = "เสียงหญิงวัยยี่สิบ สุขุมใจเย็น",
	neutral_alert = "เสียงกลาง กระฉับกระเฉง ตื่นตัว",
	male_30s_firm = "เสียงชายวัยสามสิบ หนักแน่น",
	female_30s_soft = "เสียงหญิงวัยสามสิบ นุ่มนวล",
	neutral_relaxed = "เสียงกลาง สบายๆ เป็นกันเอง",
	male_20s_loud = "เสียงชายวัยยี่สิบ ดังฟังชัด ลุยๆ",
	neutral_cheerful = "เสียงกลาง สดใส ร่าเริง",
})

for _, province in pairs(Provinces) do
	table.freeze(province.problemsTh)
	table.freeze(province)
end
table.freeze(Provinces)

for _, job in pairs(Jobs) do
	table.freeze(job.start)
	table.freeze(job)
end
table.freeze(Jobs)

for _, card in pairs(Cards) do
	table.freeze(card)
end
table.freeze(Cards)

local GameData = {}

GameData.Provinces = Provinces
GameData.Jobs = Jobs
GameData.Cards = Cards
GameData.UiText = UiText
GameData.VoiceLabels = VoiceLabels
GameData.TELEPORT_DATA_VERSION = Constants.TELEPORT_DATA_VERSION

local function isEnabledProvince(provinceId: string): boolean
	for _, id in ipairs(Constants.ENABLED_PROVINCES) do
		if id == provinceId then
			return true
		end
	end
	return false
end

local function isEnabledJob(jobId: string): boolean
	for _, id in ipairs(Constants.ENABLED_JOBS) do
		if id == jobId then
			return true
		end
	end
	return false
end

-- แปลงค่า FutureIndex (0..100) เป็นระดับอนาคต Good / Mid / Bad
function GameData.GetTierFromValue(value: number): Tier
	if type(value) ~= "number" or value ~= value then
		return "Bad"
	end
	if value >= Constants.TIER_GOOD then
		return "Good"
	elseif value >= Constants.TIER_MID then
		return "Mid"
	else
		return "Bad"
	end
end

-- สร้างข้อมูลสำหรับส่งข้าม Place ผ่าน TeleportService
function GameData.BuildTeleportData(province: string, job: string, cardId: string): TeleportPayload
	if type(province) ~= "string" or GameData.Provinces[province] == nil then
		error(string.format("BuildTeleportData: ไม่พบจังหวัด '%s'", tostring(province)))
	end
	if not isEnabledProvince(province) then
		error(string.format("BuildTeleportData: จังหวัด '%s' ยังไม่เปิดใช้งาน", province))
	end
	if type(job) ~= "string" or GameData.Jobs[job] == nil then
		error(string.format("BuildTeleportData: ไม่พบอาชีพ '%s'", tostring(job)))
	end
	if not isEnabledJob(job) then
		error(string.format("BuildTeleportData: อาชีพ '%s' ยังไม่เปิดใช้งาน", job))
	end
	local card = if type(cardId) == "string" then GameData.Cards[cardId] else nil
	if card == nil then
		error(string.format("BuildTeleportData: ไม่พบการ์ด '%s'", tostring(cardId)))
	end
	if card.jobId ~= job then
		error(string.format("BuildTeleportData: การ์ด '%s' ไม่ตรงกับอาชีพ '%s'", cardId, job))
	end

	return {
		v = Constants.TELEPORT_DATA_VERSION,
		province = province,
		job = job,
		cardId = cardId,
	}
end

-- ตรวจสอบความถูกต้องของข้อมูลย้ายแมพที่รับมาจาก TeleportData
function GameData.ValidateTeleportData(raw: any): (boolean, string?, TeleportPayload?)
	if type(raw) ~= "table" then
		return false, "TeleportData ต้องเป็นตาราง", nil
	end
	if raw.v ~= Constants.TELEPORT_DATA_VERSION then
		return false, string.format("เวอร์ชัน TeleportData ไม่รองรับ (%s)", tostring(raw.v)), nil
	end
	if type(raw.province) ~= "string" or GameData.Provinces[raw.province] == nil then
		return false, string.format("จังหวัดไม่ถูกต้อง (%s)", tostring(raw.province)), nil
	end
	if not isEnabledProvince(raw.province) then
		return false, string.format("จังหวัด '%s' ยังไม่เปิดใช้งาน", raw.province), nil
	end
	if type(raw.job) ~= "string" or GameData.Jobs[raw.job] == nil then
		return false, string.format("อาชีพไม่ถูกต้อง (%s)", tostring(raw.job)), nil
	end
	if not isEnabledJob(raw.job) then
		return false, string.format("อาชีพ '%s' ยังไม่เปิดใช้งาน", raw.job), nil
	end
	if type(raw.cardId) ~= "string" or GameData.Cards[raw.cardId] == nil then
		return false, string.format("การ์ดไม่ถูกต้อง (%s)", tostring(raw.cardId)), nil
	end
	local card = GameData.Cards[raw.cardId]
	if card.jobId ~= raw.job then
		return false, string.format("การ์ด '%s' ไม่ตรงกับอาชีพ '%s'", raw.cardId, raw.job), nil
	end

	return true, nil, {
		v = Constants.TELEPORT_DATA_VERSION,
		province = raw.province,
		job = raw.job,
		cardId = raw.cardId,
	}
end

local function assertNonEmptyString(value: any, fieldPath: string)
	if type(value) ~= "string" or value == "" then
		error(string.format("GameData.validate: %s ต้องเป็นข้อความที่ไม่ว่าง", fieldPath), 2)
	end
end

function GameData.validate()
	-- 1. ตรวจข้อมูลจังหวัดทั้งหมด
	for provinceId, province in pairs(GameData.Provinces) do
		if province.id ~= provinceId then
			error(string.format("GameData.validate: Province key '%s' ไม่ตรงกับ id '%s'", provinceId, tostring(province.id)))
		end
		assertNonEmptyString(province.nameTh, "Provinces." .. provinceId .. ".nameTh")
		assertNonEmptyString(province.spawn, "Provinces." .. provinceId .. ".spawn")
		assertNonEmptyString(province.flavorTh, "Provinces." .. provinceId .. ".flavorTh")
		if type(province.problemsTh) ~= "table" or #province.problemsTh == 0 then
			error(string.format("GameData.validate: Provinces.%s.problemsTh ต้องมีอย่างน้อย 1 รายการ", provinceId))
		end
		for idx, problem in ipairs(province.problemsTh) do
			assertNonEmptyString(problem, string.format("Provinces.%s.problemsTh[%d]", provinceId, idx))
		end
	end

	-- 2. ตรวจข้อมูลอาชีพทั้งหมด
	for jobId, job in pairs(GameData.Jobs) do
		if job.id ~= jobId then
			error(string.format("GameData.validate: Job key '%s' ไม่ตรงกับ id '%s'", jobId, tostring(job.id)))
		end
		assertNonEmptyString(job.nameTh, "Jobs." .. jobId .. ".nameTh")
		assertNonEmptyString(job.descTh, "Jobs." .. jobId .. ".descTh")
		if type(job.weight) ~= "number" or job.weight <= 0 then
			error(string.format("GameData.validate: Jobs.%s.weight ต้องเป็นตัวเลขมากกว่า 0", jobId))
		end
		if type(job.start) ~= "table" then
			error(string.format("GameData.validate: Jobs.%s.start หายไป", jobId))
		end
		if type(job.start.Money) ~= "number" or job.start.Money < 0 then
			error(string.format("GameData.validate: Jobs.%s.start.Money ต้องไม่ต่ำกว่า 0", jobId))
		end
		if type(job.start.Health) ~= "number" or job.start.Health < 0 or job.start.Health > 100 then
			error(string.format("GameData.validate: Jobs.%s.start.Health ต้องอยู่ระหว่าง 0 ถึง 100", jobId))
		end
	end

	-- 3. ตรวจการ์ดตัวละครทั้งหมดและนับจำนวนการ์ดต่ออาชีพ
	local cardsPerJob: { [string]: number } = {}
	for cardId, card in pairs(GameData.Cards) do
		if card.id ~= cardId then
			error(string.format("GameData.validate: Card key '%s' ไม่ตรงกับ id '%s'", cardId, tostring(card.id)))
		end
		if GameData.Jobs[card.jobId] == nil then
			error(string.format("GameData.validate: Card '%s' อ้างอิง jobId '%s' ที่ไม่มีอยู่ใน GameData.Jobs", cardId, tostring(card.jobId)))
		end
		assertNonEmptyString(card.nameTh, "Cards." .. cardId .. ".nameTh")
		assertNonEmptyString(card.traitTh, "Cards." .. cardId .. ".traitTh")
		assertNonEmptyString(card.voiceTag, "Cards." .. cardId .. ".voiceTag")
		if not VALID_ENDINGS[card.ending] then
			error(string.format("GameData.validate: Card '%s' มี ending '%s' ไม่ถูกต้อง", cardId, tostring(card.ending)))
		end
		cardsPerJob[card.jobId] = (cardsPerJob[card.jobId] or 0) + 1
	end

	-- 4. ตรวจ ENABLED_PROVINCES
	if #Constants.ENABLED_PROVINCES == 0 then
		error("GameData.validate: Constants.ENABLED_PROVINCES ต้องมีอย่างน้อย 1 จังหวัด")
	end
	for _, provinceId in ipairs(Constants.ENABLED_PROVINCES) do
		if GameData.Provinces[provinceId] == nil then
			error(string.format("GameData.validate: ENABLED_PROVINCES มี '%s' ที่ไม่มีอยู่ใน GameData.Provinces", provinceId))
		end
	end

	-- 5. ตรวจ ENABLED_JOBS และการ์ดครบ 3 ใบต่ออาชีพที่เปิดใช้งาน
	if #Constants.ENABLED_JOBS == 0 then
		error("GameData.validate: Constants.ENABLED_JOBS ต้องมีอย่างน้อย 1 อาชีพ")
	end
	for _, jobId in ipairs(Constants.ENABLED_JOBS) do
		if GameData.Jobs[jobId] == nil then
			error(string.format("GameData.validate: ENABLED_JOBS มี '%s' ที่ไม่มีอยู่ใน GameData.Jobs", jobId))
		end
		local count = cardsPerJob[jobId] or 0
		if count ~= 3 then
			error(string.format("GameData.validate: อาชีพที่เปิดใช้งาน '%s' ต้องมีการ์ดครบ 3 ใบ (พบ %d ใบ)", jobId, count))
		end
	end
end

return GameData
