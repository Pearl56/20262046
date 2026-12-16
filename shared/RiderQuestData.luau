--!strict

-- ข้อมูลฉาก บทพูด และออเดอร์ของอาชีพไรเดอร์ (เก็บข้อความภาษาไทยทั้งหมดไว้ใน Shared)
export type ItemKind = "Dry" | "HotFood" | "Medicine" | "Fragile"

export type DialogueLine = {
	id: string,
	speaker: string,
	text: string,
	callName: boolean?,
	shotIndex: number,
	duration: number,
}

export type OrderSpec = {
	id: string,
	index: number,
	titleTh: string,
	pickupNameTh: string,
	dropNameTh: string,
	pickupMarker: string,
	dropMarker: string,
	itemKind: ItemKind,
	itemKindLabelTh: string,
	tipBase: number,
	tutorialHintTh: string,
	isOptionalJoke: boolean?,
	startsNengRace: boolean?,
}

local RiderQuestData = {}

RiderQuestData.LightingQ1 = table.freeze({
	ClockTime = 6.3,
	Brightness = 2.1,
	Ambient = Color3.fromRGB(110, 96, 82),
	OutdoorAmbient = Color3.fromRGB(132, 112, 92),
	AtmosphereDensity = 0.28,
	AtmosphereColor = Color3.fromRGB(242, 198, 152),
	AtmosphereDecay = Color3.fromRGB(186, 142, 108),
})

-- บทพูดเปิดเควส 1: รอบเช้า (ตรงตามเอกสาร "บทเปิดเควสและฉาก: ไรเดอร์" + บททักตอนตื่น)
RiderQuestData.Q1OpeningLines = table.freeze({
	table.freeze({
		id = "RIDER_Q1_MINT_AWAKE",
		speaker = "มิ้นท์",
		text = "พี่{playerName} ตื่นแล้วหรอ!",
		callName = true,
		shotIndex = 2,
		duration = 2.6,
	}),
	table.freeze({
		id = "RIDER_Q1_MINT_WAKE",
		speaker = "มิ้นท์",
		text = "วันนี้กลับมากินข้าวเย็นด้วยกันนะ หนูทำการบ้านเสร็จแล้วจะวาดรูปให้ดู",
		callName = false,
		shotIndex = 2,
		duration = 4.2,
	}),
	table.freeze({
		id = "RIDER_Q1_PLAYER_REPLY",
		speaker = "{playerName}",
		text = "ได้เลย รอพี่นะ",
		callName = false,
		shotIndex = 2,
		duration = 2.4,
	}),
	table.freeze({
		id = "RIDER_Q1_MINT_MASK",
		speaker = "มิ้นท์",
		text = "ใส่หน้ากากด้วยนะ ฝุ่นวันนี้ดูแปลกๆ",
		callName = false,
		shotIndex = 2,
		duration = 3.2,
	}),
	table.freeze({
		id = "RIDER_Q1_JOKE_GREET",
		speaker = "ลุงโจ๊ก",
		text = "อ้าว {playerName}! มาทันพอดี โจ๊กร้อนๆ เลย กินก่อนไปทำงาน",
		callName = true,
		shotIndex = 3,
		duration = 3.6,
	}),
	table.freeze({
		id = "RIDER_Q1_JOKE_CANAL",
		speaker = "ลุงโจ๊ก",
		text = "ช่วงนี้น้ำในคลองหลังตลาดเน่าไปหมด ปลาลอยตาย ลุงเลยบอกยัยใบเตย นักข่าวที่แวะมากินทุกเช้า ให้ไปดูแล้ว",
		callName = false,
		shotIndex = 4,
		duration = 4.4,
	}),
}) :: { DialogueLine }

RiderQuestData.Q1MidLines = table.freeze({
	NENG_DARE = table.freeze({
		id = "RIDER_Q1_NENG_DARE",
		speaker = "พี่เหน่ง",
		text = "เฮ้ย มาแข่งกัน ใครถึงจุดส่งที่สองก่อน เลี้ยงกาแฟ!",
		callName = false,
		shotIndex = 0,
		duration = 4.0,
	}),
	NENG_WIN = table.freeze({
		id = "RIDER_Q1_NENG_WIN",
		speaker = "พี่เหน่ง",
		text = "โห ไวจริงเว้ย! เอ้า เอาค่ากาแฟไป +50 บาท!",
		callName = false,
		shotIndex = 0,
		duration = 3.5,
	}),
	NENG_LOSE = table.freeze({
		id = "RIDER_Q1_NENG_LOSE",
		speaker = "พี่เหน่ง",
		text = "ฮ่าๆ ช้ากว่าพี่ไปนิดเดียว เอาไว้รอบหน้าแก้มือใหม่นะ!",
		callName = false,
		shotIndex = 0,
		duration = 3.5,
	}),
	JOKE_ASK = table.freeze({
		id = "RIDER_Q1_JOKE_ASK",
		speaker = "ลุงโจ๊ก",
		text = "ฝากถุงนี้ไปส่งป้าข้างบ้านหน่อยได้ไหม ทางผ่านพอดี ไม่มีค่าส่งนะ ลุงจ่ายเป็นโจ๊กถุงเดียว",
		callName = false,
		shotIndex = 0,
		duration = 0,
	}),
})

RiderQuestData.Q1JokeChoices = table.freeze({
	Accept = "ช่วยลุงส่งโจ๊กให้ป้า (ได้ธงเพื่อนลุงโจ๊ก · อ้อม ~25 วินาที)",
	Decline = "ขอโทษนะลุง วันนี้เวลาน้อย (จบงานเก็บโบนัสดาว)",
})

-- ออเดอร์เควส 1: รอบเช้า (3 จุดส่งตามสเปก)
RiderQuestData.Q1Orders = table.freeze({
	table.freeze({
		id = "Q1_ORDER_1",
		index = 1,
		titleTh = "ข้าวแกงมื้อเช้า → ตึกออฟฟิศ",
		pickupNameTh = "ร้านข้าวแกงตลาดเช้า",
		dropNameTh = "ตึกออฟฟิศริมถนนใหญ่",
		pickupMarker = "Marker_Q1_Pickup1",
		dropMarker = "Marker_Q1_Drop1",
		itemKind = "Dry" :: ItemKind,
		itemKindLabelTh = "ของแห้ง/กล่องอาหาร",
		tipBase = 20,
		tutorialHintTh = "ขับด้วย WASD · กด Space ยกล้อข้ามกองลัง · กด Shift เร่ง Boost บนทางตรง!",
	}),
	table.freeze({
		id = "Q1_ORDER_2",
		index = 2,
		titleTh = "ชุดยาเปราะบาง → คอนโด (แข่งกับพี่เหน่ง!)",
		pickupNameTh = "ร้านขายยาหน้าตลาด",
		dropNameTh = "คอนโดสุขุม",
		pickupMarker = "Marker_Q1_Pickup2",
		dropMarker = "Marker_Q1_Drop2",
		itemKind = "Fragile" :: ItemKind,
		itemKindLabelTh = "พัสดุเปราะ (ระวังชน!)",
		tipBase = 30,
		tutorialHintTh = "พัสดุเปราะชนแล้วสภาพลด -15! แข่งกับพี่เหน่งถึงคอนโดก่อนรับโบนัส +50฿",
		startsNengRace = true,
	}),
	table.freeze({
		id = "Q1_ORDER_3",
		index = 3,
		titleTh = "โจ๊กร้อนลุงโจ๊ก → ป้าข้างบ้าน",
		pickupNameTh = "แผงโจ๊กลุงโจ๊ก",
		dropNameTh = "บ้านป้าข้างบ้าน (ซอยใน)",
		pickupMarker = "Marker_Q1_Pickup3",
		dropMarker = "Marker_Q1_Drop3",
		itemKind = "HotFood" :: ItemKind,
		itemKindLabelTh = "อาหารร้อน",
		tipBase = 0,
		tutorialHintTh = "ส่งโจ๊กร้อนถึงมือป้าข้างบ้าน (ได้รับธง JOKE_FRIEND!)",
		isOptionalJoke = true,
	}),
}) :: { OrderSpec }

RiderQuestData.UiText = table.freeze({
	Quest1Title = "เควส 1: รอบเช้า (2026)",
	SkipCutscene = "ข้ามคัตซีน ›",
	NextCutscene = "ต่อไป ›",
	CutsceneHint = "ปี 2026 · ห้องเช่าหลังตลาดเช้า",
	PhasePickupFormat = "ไปรับของ: %s",
	PhaseDropFormat = "นำไปส่ง: %s",
	DurabilityLabel = "สภาพสินค้า",
	EasyModeOn = "โหมดสบาย: เปิด",
	EasyModeOff = "โหมดสบาย: ปิด",
	ArrowOn = "ลูกศรนำทาง: เปิด",
	ArrowOff = "ลูกศรนำทาง: ปิด",
	SummaryTitle = "จบเควส 1: รอบเช้า!",
	SummarySubtitle = "ฟ้าฝั่งตะวันตกเริ่มขุ่นขึ้น... ข้อความแจ้งเตือนค่าฝุ่นดังขึ้นบนมือถือ",
	ReplayButton = "เล่นเควส 1 อีกรอบ",
	HopSuccessToast = "ยกล้อข้ามสำเร็จ!",
	StumbleToast = "สะดุดสิ่งกีดขวาง!",
})

-- แทนค่า {playerName} และ {ending} ในบทพูดอย่างปลอดภัย
function RiderQuestData.FormatLine(rawText: string, playerName: string, endingTh: string?): string
	local result = string.gsub(rawText, "{playerName}", playerName)
	result = string.gsub(result, "{ending}", endingTh or "")
	return result
end

return RiderQuestData
