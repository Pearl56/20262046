--!strict

-- ค่าตัวเลขตั้งต้นทั้งหมดของเกมเพลย์อาชีพไรเดอร์ (เก็บไว้ที่เดียวเพื่อปรับสมดุลได้ง่าย)
local RiderConstants = table.freeze({
	-- การขับขี่ (สกู๊ตเตอร์อาร์เคด)
	SPEED_NORMAL = 28,
	SPEED_BOOST = 44,
	BOOST_DURATION = 2.0,
	BOOST_COOLDOWN = 6.0,
	HOP_HEIGHT = 4.0,
	HOP_MAX_OBSTACLE_HEIGHT = 3.0,
	HOP_COOLDOWN = 0.65,
	STUMBLE_DURATION = 0.8,
	STUMBLE_SPEED_MULT = 0.4,
	LOW_HEALTH_SPEED_MULT = 0.7, -- สุขภาพถึง 0 ความเร็วลด 30%
	WADE_DEEP_WATER_SPEED = 8,
	FOV_NORMAL = 70,
	FOV_BOOST = 80,
	MAX_LEAN_DEGREES = 18,
	WHEELIE_PITCH_DEGREES = 16,

	-- โหมดสบาย (Assist Mode)
	EASY_MODE_TIME_MULT = 1.3,
	EASY_MODE_HEALTH_LOSS_MULT = 0.5,

	-- สภาพสินค้า (0 ถึง 100)
	ITEM_DURABILITY_MAX = 100,
	DRY_CRASH_LOSS = 5,
	HOT_FOOD_GRACE_SECONDS = 30,
	HOT_FOOD_DECAY_PER_SEC = 1,
	MEDICINE_WATER_DECAY_PER_SEC = 5,
	FRAGILE_CRASH_LOSS = 15,

	-- ทิปและดาว
	TIP_FULL_MIN = 70,
	TIP_HALF_MIN = 40,
	STAR_BONUS_1 = 0.0,
	STAR_BONUS_2 = 0.2,
	STAR_BONUS_3 = 0.4,

	-- น้ำท่วม 4 ระดับ (ความเร็วตัวคูณ)
	WATER_LEVEL_SPEED_MULT = table.freeze({
		[0] = 1.0,
		[1] = 0.85,
		[2] = 0.60,
		[3] = 0.2857, -- ~8 studs/s จาก 28
		[4] = 0.0,
	}),

	-- โซนฝุ่นแดงและหน้ากาก
	DUST_HEALTH_LOSS_PER_SEC = 0.8,
	MASK_REDUCTION = 0.7,
	MASK_DURATION = 30,

	-- เควส 1: รอบเช้า
	Q1_TIME_LIMIT = 150,
	Q1_BASE_MONEY = 120,
	Q1_HEALTH_DELTA = -2,
	Q1_NENG_RACE_BONUS = 50,
	Q1_NENG_RACE_DURATION = 26, -- เวลาที่พี่เหน่งวิ่งจาก Pickup2 -> Drop2
	Q1_PICKUP_RADIUS = 18,
	Q1_DROP_RADIUS = 18,
	Q1_RETRY_TIME_BONUS_STEP = 0.2, -- พลาดซ้ำเพิ่มเวลาให้อัตโนมัติทีละ 20%
})

return RiderConstants
