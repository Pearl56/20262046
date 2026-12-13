# สเปกงาน เฟส 0 และ 1 (สำหรับ Antigravity)

เกม Roblox ชีวิตคนไทย 2026 ถึง 2046
Claude เขียนสเปกและตรวจงาน · Antigravity เขียนโค้ด · เจ้าของโปรเจกต์ทดสอบในเกมและตัดสินสุดท้าย

> วิธีใช้ไฟล์นี้: วางไว้ในโฟลเดอร์โปรเจกต์ (เช่น `docs/SPEC_PHASE_0_1.md`) แล้วสั่ง Antigravity ให้อ่านไฟล์ และทำ **ทีละข้อเท่านั้น** เช่น "อ่าน docs/SPEC_PHASE_0_1.md แล้วทำข้อ 0.1 อย่างเดียว ห้ามเริ่มข้ออื่น"

ถ้าโปรเจกต์มี `GameData.lua` และ `RoleService.server.lua` รุ่นร่างแรกอยู่ ให้ **เขียนใหม่ตามเอกสารนี้ทั้งหมด** (ร่างแรกใช้ค่าโลกร่วมและ `_G` ซึ่งเลิกใช้แล้ว)

## กติกาทั่วไป (ใช้กับทุกข้อ)

- ส่งทำทีละข้อตามลำดับ 0.1, 0.3, 0.4, 1.1 ถึง 1.6 ข้อที่ยังไม่ผ่านการตรวจ ห้ามเริ่มข้อถัดไป
- เกมเล่นคนเดียว: ข้อมูลทุกอย่างเป็นของผู้เล่นแต่ละคน ไม่มีค่าโลกร่วมกันทั้งเซิร์ฟเวอร์
- ทุกไฟล์ขึ้นต้น `--!strict` ใช้ `task.wait` และ `task.spawn` ห้ามใช้ `wait`, `spawn`, `_G`
- เซิร์ฟเวอร์เป็นผู้ตัดสิน ไคลเอนต์ส่งได้แค่ "คำขอ" ทุก RemoteEvent ต้องตรวจชนิดข้อมูลและสถานะ (Stage) ของผู้เล่นก่อนทำเสมอ
- ข้อความภาษาไทยที่ผู้เล่นเห็นอยู่ใน GameData ไม่ฝังในลอจิก
- ห้ามทำเกินขอบเขตของข้อ: ไม่มีเควส บทสนทนา เสียง และ DataStore ในเฟสนี้
- ก่อนส่งงาน ชุดทดสอบ (ข้อ 0.4) ต้องผ่านทั้งหมด และแนบรายงานส่งงานตามแบบท้ายเอกสาร

---

## เฟส 0: เตรียมฐาน

### 0.1 โครงโฟลเดอร์และกฎตั้งชื่อ

```
ReplicatedStorage
  Shared
    GameData      (ModuleScript) ข้อมูลล้วน ไม่มีลอจิก ยกเว้น validate()
    Constants     (ModuleScript)
  Remotes         (Folder) RemoteEvent ทั้งหมด
ServerScriptService
  Main            (Script) เรียก Start() ของทุก Service ตามลำดับ
  Services        (Folder) PlayerStateService, RoleService, CardService
  Tests           (Folder) TestRunner และไฟล์ทดสอบ
StarterPlayer > StarterPlayerScripts
  Client          (Folder) ClientMain และ Controllers/
Workspace
  Zones > Bangkok (Folder) Spawn_Bangkok ฯลฯ
```

| หมวด | รูปแบบ | ตัวอย่าง |
|---|---|---|
| provinceId | PascalCase | Bangkok, Korat, ChiangRai, Phangnga |
| jobId | PascalCase | Rider, Journalist, Conservationist, Farmer, Doctor, BusinessOwner |
| cardId | JOB_NAME ตัวพิมพ์ใหญ่ | RIDER_TON |
| ธงเรื่อง (flag) | UPPER_SNAKE | STORY_VERIFIED |
| Attribute บน Player | PascalCase | Province, Job, CardId, Money, Health, FutureIndex, Stage |
| RemoteEvent | PascalCase | RoleOffer, RoleReroll, RoleConfirm, CardOffer, CardPick |
| วัตถุในแมพ | ตามชนิด | Spawn_Bangkok, NPC_Mint, Marker_Q1_Start |

**Constants** (ต้องมีทั้งหมดนี้):

```
FUTURE_START = 50
TIER_GOOD = 65
TIER_MID = 40
MAX_REROLLS = 1
ENABLED_PROVINCES = { "Bangkok" }
ENABLED_JOBS = { "Rider", "Journalist", "Conservationist" }
```

**ตรวจรับ:** โครงสร้างตรงตามแผนผัง, Constants ครบ, มีคอมเมนต์สั้นๆ ใน Main อธิบายลำดับการ Start

### 0.3 ทดสอบการเชื่อมต่อกับ Studio

สร้าง Script ชื่อ `Ping` ใน ServerScriptService ที่ `print("PING_OK")` แล้วรันโหมด Play อ่านข้อความจาก Output กลับมาให้ได้ จากนั้นแก้ข้อความเป็น `PING_OK_2` แล้วรันซ้ำเพื่อยืนยันว่าแก้ได้จริง

**ตรวจรับ:** รายงานว่าใช้ทางไหน (Studio MCP, Rojo หรือคัดลอกวาง) พร้อมข้อจำกัดที่พบ ถ้าอ่าน Output ไม่ได้ ให้บอกชัดๆ เพื่อเปลี่ยนวิธีรายงานผลทดสอบ

### 0.4 ชุดทดสอบอัตโนมัติ

สร้าง `TestRunner` ที่มีฟังก์ชัน `test(name, fn)` พิมพ์ `PASS: name` หรือ `FAIL: name (เหตุผล)` และสรุปจำนวนท้ายรอบ รันอัตโนมัติเมื่อเป็น Studio เท่านั้น (`RunService:IsStudio()`) ข้อ 1.1 ถึง 1.6 ต้องเพิ่มเทสต์ของตัวเองเข้าไป

**ตรวจรับ:** กด Play แล้วเห็นสรุป เช่น `TESTS: 12 passed, 0 failed`

---

## เฟส 1: ระบบแกน

### 1.1 GameData

โครงสร้าง:

```
GameData.Provinces[provinceId] = { id, nameTh, spawn, problemsTh = {string}, flavorTh }
GameData.Jobs[jobId]           = { id, nameTh, descTh, weight, start = { Money, Health } }
GameData.Cards[cardId]         = { id, jobId, nameTh, traitTh, voiceTag, ending }
GameData.validate()            -- error() ถ้าข้อมูลขัดแย้งกัน
```

**จังหวัด:**

| provinceId | nameTh | spawn | problemsTh |
|---|---|---|---|
| Bangkok | กรุงเทพฯ | Spawn_Bangkok | ฝุ่น PM2.5, น้ำท่วม, ขยะ, ค่าครองชีพ |
| Korat | นครราชสีมา | Spawn_Korat | ภัยแล้ง, หนี้เกษตรกร |
| ChiangRai | เชียงราย | Spawn_ChiangRai | หมอกควัน, น้ำท่วมฉับพลัน |
| Phangnga | พังงา | Spawn_Phangnga | ปะการังฟอกขาว, น้ำทะเลสูงขึ้น |

(`flavorTh` ของแต่ละจังหวัด: ใส่ประโยคสั้นๆ 1 ประโยคบรรยายบรรยากาศ ตามที่เห็นสมควร)

**อาชีพ (weight ทุกอาชีพ = 1 ไว้ก่อน):**

| jobId | nameTh | Money | Health | descTh |
|---|---|---|---|---|
| Rider | ไรเดอร์ | 350 | 70 | ส่งของฝ่าฝุ่นและน้ำท่วม ทุกนาทีมีค่า |
| Journalist | นักข่าว | 350 | 85 | ขุดความจริงที่บางคนไม่อยากให้เปิดเผย |
| Conservationist | นักอนุรักษ์ | 200 | 90 | ลงมือปกป้องธรรมชาติด้วยสองมือและทีมอาสา |
| Farmer | เกษตรกร | 300 | 90 | พึ่งพาน้ำและอากาศโดยตรง ทุกการเปลี่ยนแปลงกระทบรายได้ |
| Doctor | หมอ/พยาบาล | 600 | 75 | เห็นผู้ป่วยจากมลพิษและภัยพิบัติเพิ่มขึ้นทุกวัน |
| BusinessOwner | เจ้าของธุรกิจ | 1500 | 85 | กำไรหรือสิ่งแวดล้อม ทุกการตัดสินใจมีราคา |

**การ์ดตัวละคร (เฉพาะ 3 อาชีพแรก):**

| cardId | nameTh | traitTh | voiceTag | ending |
|---|---|---|---|---|
| RIDER_TON | ต้น | ปากไว กวนๆ | male_20s_playful | krub |
| RIDER_NAMFON | น้ำฝน | ใจเย็น สุขุม | female_20s_calm | ka |
| RIDER_JE | เจ | ขี้กังวลแต่ใจสู้ | neutral_alert | neutral |
| JOURNALIST_PHUPHA | ภูผา | กล้า ลุยก่อน | male_30s_firm | krub |
| JOURNALIST_PRAEW | แพรว | ละเอียด ช่างสังเกต | female_30s_soft | ka |
| JOURNALIST_GAN | กัน | สบายๆ คุยเก่ง | neutral_relaxed | neutral |
| CONSERVATIONIST_OAT | โอ๊ต | ลุยตรงไปตรงมา ใจซื่อ | male_20s_loud | krub |
| CONSERVATIONIST_THARA | ธารา | อ่อนโยน รักสัตว์ | female_30s_soft | ka |
| CONSERVATIONIST_PLUEM | ปลื้ม | ร่าเริง มองโลกดี | neutral_cheerful | neutral |

**ตรวจรับ:** `validate()` ผ่าน, เทสต์ตรวจว่าทุกการ์ดอ้างอิง jobId ที่มีจริง, ทุกอาชีพใน ENABLED_JOBS มีการ์ดครบ 3 ใบ, ทุกจังหวัดใน ENABLED_PROVINCES มีอยู่ใน Provinces

### 1.2 PlayerStateService

เก็บสถานะต่อผู้เล่นฝั่งเซิร์ฟเวอร์: Money (ไม่ต่ำกว่า 0), Health (0 ถึง 100), FutureIndex (0 ถึง 100 เริ่มที่ FUTURE_START), ธงเรื่อง (ชุดข้อความ)

ฟังก์ชันที่ต้องมี: `Init(player, jobId)`, `AddMoney(player, delta)`, `AddHealth(player, delta)`, `AddFutureIndex(player, delta)`, `SetFlag(player, flag)`, `HasFlag(player, flag): boolean`, `GetTier(player): "Good" | "Mid" | "Bad"`, `Reset(player)`

ข้อกำหนด:

- ทุกครั้งที่ค่าตัวเลขเปลี่ยน อัปเดต Attribute บน Player (Money, Health, FutureIndex)
- ธงเรื่องคัดลอกเป็น Attribute `Flag_<NAME>` = true
- ไม่มีลูปลดค่าอัตโนมัติ ไม่ใช้ leaderstats
- Health ถึง 0 ไม่ทำให้ตัวละครตาย (แค่ clamp ที่ 0 และมี BindableEvent `HealthDepleted` ว่างไว้)
- ล้างข้อมูลเมื่อผู้เล่นออก

**ตรวจรับ:** เทสต์ clamp ทุกค่า, เทสต์ GetTier ที่ 64, 65, 39, 40, เทสต์ธงตั้งแล้วอ่านได้, เทสต์ว่าไม่มี task ที่เปลี่ยนค่าเองโดยไม่มีคำสั่ง

### 1.3 RoleService (สุ่มจังหวัดและอาชีพ)

Stage ของผู้เล่น (เก็บเป็น Attribute `Stage`): `Rolling` → `PickingCard` → `Playing` ทุก Remote ต้องตรวจ Stage ถูกต้อง

ลำดับ:

1. ผู้เล่นเข้า → เซิร์ฟเวอร์สุ่มคู่ (จังหวัดจาก ENABLED_PROVINCES แบบเท่ากัน, อาชีพจาก ENABLED_JOBS ตาม weight)
2. ส่ง `RoleOffer` { province, job, rerollsLeft }
3. ผู้เล่นกด `RoleReroll` ได้ไม่เกิน MAX_REROLLS ครั้ง ผลใหม่ต้อง **ไม่ซ้ำ** คู่เดิม
4. กด `RoleConfirm` แล้วเซิร์ฟเวอร์ล็อกบทบาท ตั้ง Attribute Province และ Job เรียก `PlayerStateService.Init` และเปลี่ยน Stage เป็น `PickingCard`

**ตรวจรับ:** เทสต์สุ่ม 300 ครั้งต้องไม่ออกนอก ENABLED_*, เทสต์ reroll ครั้งที่ 2 ถูกปฏิเสธ, เทสต์ reroll แล้วไม่ได้คู่เดิม, เทสต์ Remote ที่ส่งผิด Stage ถูกเมิน (ไม่ error)

### 1.4 UI วงล้อสุ่มและการ์ด "คุณคือ..."

ฝั่งไคลเอนต์ แสดงเมื่อรับ `RoleOffer`: แอนิเมชันวงล้อ 2 ถึง 3 วินาที (จังหวัดก่อน แล้วอาชีพ) ชะลอลงจนหยุด จากนั้นแสดงการ์ดผล: ชื่อจังหวัด ชื่ออาชีพ คำอธิบาย (`descTh`) ปัญหาหลักของจังหวัด ปุ่ม "เริ่ม" (ส่ง RoleConfirm) และปุ่ม "สุ่มใหม่ (เหลือ N)" ซึ่งซ่อนเมื่อหมดสิทธิ์

ข้อกำหนด: ปุ่มกดได้บนมือถือ (สูงอย่างน้อย 44 พิกเซล) ห้ามกดซ้ำระหว่างวงล้อหมุน ข้อความต้องแสดงภาษาไทยได้ถูกต้อง ถ้าฟอนต์ที่เลือกแสดงไทยผิด ให้รายงานชื่อฟอนต์ที่ลองและผล

**ตรวจรับ:** ผู้ทดสอบเล่นใน Studio แล้วเห็นวงล้อ ผลสุ่ม กดสุ่มใหม่ได้ 1 ครั้ง และกดเริ่มได้

### 1.5 HUD พื้นฐาน

แสดงตลอดการเล่นเมื่อ Stage เป็น Playing: Money (ตัวเลข), Health (แถบ 0 ถึง 100), FutureIndex (แถบพร้อมป้ายระดับ ดี/กลาง/แย่ ตาม GetTier) อ่านจาก Attribute ของ Player เมื่อค่าเปลี่ยน ให้แถบเลื่อนอย่างนุ่มนวลและมีตัวเลขส่วนต่างลอยขึ้นสั้นๆ (เช่น +300, -15)

**ตรวจรับ:** ใช้คำสั่งดีบั๊กใน Studio เปลี่ยนค่าแล้ว HUD อัปเดตทันทีและไม่ซ้อนทับกัน คำสั่งดีบั๊กต้องทำงานเฉพาะใน Studio

### 1.6 CardService และหน้าเลือกการ์ด

เมื่อ Stage เป็น `PickingCard` เซิร์ฟเวอร์ส่ง `CardOffer` เป็นรายการ cardId ของอาชีพนั้น (สลับลำดับสุ่ม) ไคลเอนต์แสดงการ์ด 3 ใบ: ชื่อ นิสัย (`traitTh`) และป้ายน้ำเสียง (แสดงเป็นข้อความอ่านง่าย เช่น "เสียงชายวัยยี่สิบ ขี้เล่น") ผู้เล่นกดเลือกแล้วส่ง `CardPick` เซิร์ฟเวอร์ตรวจว่า cardId อยู่ในรายการที่เสนอ ตั้ง Attribute `CardId` เปลี่ยน Stage เป็น `Playing` แล้ววาร์ปไปที่ `Spawn_<provinceId>` (ถ้าไม่พบให้ `warn` และคงตำแหน่งเดิม ไม่ error)

**ตรวจรับ:** เทสต์ส่ง cardId ของอาชีพอื่นถูกปฏิเสธ, เทสต์เลือกซ้ำหลังเลือกแล้วถูกเมิน, เล่นจริงแล้วไหลต่อเนื่องตั้งแต่เข้าเกมจนเห็น HUD

---

## ลำดับส่งและเกณฑ์ผ่านเฟส

1. 0.1 → 0.3 → 0.4
2. 1.1 → 1.2 → 1.3
3. 1.4 และ 1.6 (UI) → 1.5

**เฟส 1 ผ่านเมื่อ:** เข้าเกมใหม่ทุกครั้งต้องผ่านวงล้อ → เลือกการ์ด → เห็น HUD โดยไม่มี error ใน Output และชุดทดสอบผ่านทั้งหมด

## รายงานส่งงาน (แนบทุกครั้ง)

- ข้อที่ทำ และรายการไฟล์ที่สร้างหรือแก้ พร้อมตำแหน่งใน Explorer
- ผลชุดทดสอบ (วางข้อความสรุปจาก Output)
- วิธีทดสอบด้วยมือที่ใช้ และสิ่งที่ยังทำไม่ได้หรือไม่แน่ใจ
- สิ่งที่ตัดสินใจเองนอกเหนือจากสเปก (ถ้ามี)
