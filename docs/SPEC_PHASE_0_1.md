# สเปกงาน เฟส 0 และ 1 ฉบับ 2 (สำหรับ Antigravity)

เกม Roblox ชีวิตคนไทย 2026 ถึง 2046
Claude เขียนสเปกและตรวจงาน · Antigravity เขียนโค้ด · เจ้าของโปรเจกต์ทดสอบในเกมและตัดสินสุดท้าย

> วิธีใช้ไฟล์นี้: วางไว้ในโฟลเดอร์โปรเจกต์ (เช่น `docs/SPEC_PHASE_0_1.md`) แล้วสั่ง Antigravity ให้อ่านไฟล์ และทำ **ทีละข้อเท่านั้น** เช่น "อ่าน docs/SPEC_PHASE_0_1.md แล้วทำข้อ 0.1 อย่างเดียว ห้ามเริ่มข้ออื่น"

ถ้าโปรเจกต์มีไฟล์ร่างเก่า (`GameData.lua`, `RoleService.server.lua`) ให้ **เขียนใหม่ตามเอกสารนี้ทั้งหมด** (ร่างเก่าใช้ค่าโลกร่วมและ `_G` ซึ่งเลิกใช้แล้ว)

## สิ่งที่เปลี่ยนจากฉบับแรก

- เกมแยกเป็น **สอง Place ใน Experience เดียว**: `Lobby` (รวมผู้เล่น สมุดบันทึก สุ่มบทบาท เลือกการ์ด) และ `Game` (โลกส่วนตัวของผู้เล่นแต่ละคน เล่นจริง HUD)
- ย้ายผู้เล่นจาก Lobby ไป Game ด้วย `TeleportService` เข้า **เซิร์ฟเวอร์ส่วนตัว** (`ReserveServer`) ทำให้ทุกคนได้โลกของตัวเอง ไม่ปนกัน
- เพิ่ม Stage `Lobby` และ `Teleporting` เพิ่มข้อ 1.7 (ย้ายข้ามแมพ)
- โค้ดที่ใช้ร่วมสองแมพ (GameData, Constants, ตัวตรวจข้อมูล) ต้องอยู่ในแพ็กเกจเดียวกัน ไม่คัดลอกแยก
- เพิ่มข้อกำหนดที่ฉบับแรกขาด: ไคลเอนต์ส่งสัญญาณพร้อมก่อนรับข้อมูล, ตัวคำนวณ tier ใช้ร่วมสองฝั่ง, ฟังก์ชันสุ่มเป็นฟังก์ชันล้วนเพื่อทดสอบได้, ตำแหน่งเกิดและตำแหน่งเกิดใหม่
- เลขข้อ 0.2 ข้ามไปโดยตั้งใจ (ไม่มีข้อนี้)

## กติกาทั่วไป (ใช้กับทุกข้อ)

- ส่งทำทีละข้อตามลำดับท้ายเอกสาร ข้อที่ยังไม่ผ่านการตรวจ ห้ามเริ่มข้อถัดไป
- ทุกข้อต้องระบุในรายงานว่าทำใน Place ไหน (Lobby, Game หรือ Shared)
- เกมเล่นคนเดียว: ข้อมูลทุกอย่างเป็นของผู้เล่นแต่ละคน ไม่มีค่าโลกร่วมกันทั้งเซิร์ฟเวอร์
- ทุกไฟล์ขึ้นต้น `--!strict` ใช้ `task.wait` และ `task.spawn` ห้ามใช้ `wait`, `spawn`, `_G`
- เซิร์ฟเวอร์เป็นผู้ตัดสิน ไคลเอนต์ส่งได้แค่ "คำขอ" ทุก RemoteEvent ต้องตรวจชนิดข้อมูลและสถานะ (Stage) ของผู้เล่นก่อนทำเสมอ และต้องกันการกดรัวด้วย debounce ต่อผู้เล่น
- เซิร์ฟเวอร์เก็บ Stage จริงในตารางของตัวเอง (Attribute `Stage` เป็นแค่สำเนาให้ไคลเอนต์อ่าน) ห้ามอ่าน Stage กลับจาก Attribute
- ข้อความภาษาไทยที่ผู้เล่นเห็นอยู่ใน GameData ไม่ฝังในลอจิก
- ห้ามทำเกินขอบเขตของข้อ: ไม่มีเควส บทสนทนา เสียง และ DataStore ในเฟสนี้ (ออกจากเกมแล้วกลับมาเริ่มที่ Lobby ใหม่ทุกครั้ง)
- **ข้อจำกัดของ Studio:** `TeleportService` ย้ายผู้เล่นข้ามแมพไม่ได้ใน Studio ส่วนที่เป็นลอจิกต้องแยกเป็นฟังก์ชันล้วนเพื่อเทสต์ใน Studio ได้ ส่วนการย้ายจริงเจ้าของโปรเจกต์ทดสอบหลัง Publish
- ก่อนส่งงาน ชุดทดสอบ (ข้อ 0.4) ต้องผ่านทั้งหมดใน Place ที่เกี่ยวข้อง และแนบรายงานส่งงานตามแบบท้ายเอกสาร

---

## เฟส 0: เตรียมฐาน

### 0.1 โครงโปรเจกต์และกฎตั้งชื่อ

โครงโฟลเดอร์ในดิสก์ (ถ้าใช้ Rojo) แยกเป็น 3 ส่วน: `shared/`, `lobby/`, `game/` โดย `lobby/` และ `game/` มีไฟล์โปรเจกต์ Rojo ของตัวเองอย่างละไฟล์ ถ้าไม่ใช้ Rojo ให้แยกเป็นสองไฟล์ Place ใน Studio และใช้ **Package** (Package Link) สำหรับส่วน Shared เพื่อให้ทั้งสอง Place ได้โค้ดชุดเดียวกัน (วิธีที่เลือกต้องรายงานในข้อ 0.3)

**ทั้งสอง Place (ส่วน Shared ผ่าน Package):**

```
ReplicatedStorage
  Shared
    GameData      (ModuleScript) ข้อมูลล้วน ไม่มีลอจิก ยกเว้น validate()
    Constants     (ModuleScript) รวมฟังก์ชันล้วน GetTierFromValue(value)
    TeleportPayload (ModuleScript) BuildTeleportData(), ValidateTeleportData() (ฟังก์ชันล้วน)
  Remotes         (Folder) RemoteEvent ของ Place นั้น
ServerScriptService
  Main            (Script) เรียก Start() ของทุก Service ตามลำดับ
  Services        (Folder)
  Tests           (Folder) TestRunner และไฟล์ทดสอบ
StarterPlayer > StarterPlayerScripts
  Client          (Folder) ClientMain และ Controllers/
```

**Place Lobby:**

```
ServerScriptService/Services: LobbyService, RoleService, CardService, TeleportService_Start (StartWorld)
Workspace
  Lobby           (Folder) ห้องทำงานล็อบบี้มุมมองบุคคลที่ 1 (ผู้เล่นนั่งอยู่กับที่ที่โต๊ะทำงาน)
    Spawn_Lobby   จุดเกิด / เก้าอี้ที่ผู้เล่นนั่งอยู่กับที่
    Desk          โต๊ะทำงานตรงหน้าผู้เล่น
    Notebook      สมุดบันทึกบนโต๊ะทำงาน (มี ProximityPrompt "เริ่มเกมที่นี่")
    CityWindow    หน้าต่างเมืองด้านหน้า (สะท้อนฉากจบล่าสุด — เตรียมโครงสำหรับเฟสถัดไป)
    MissionBoard  แผนผังภารกิจทางซ้าย (ปักหมุด 4 จังหวัด — เตรียมโครงสำหรับเฟสถัดไป)
    CollectionShelf ชั้นสะสมทางขวา (ตราประทับ การ์ด — เตรียมโครงสำหรับเฟสถัดไป)
```

> ผังห้องทำงานล็อบบี้ (มองจากด้านบน): ผู้เล่น **นั่งอยู่กับที่** มุมมองบุคคลที่ 1 (`CameraMode = LockFirstPerson`) สามารถหันมองรอบห้องได้ — ตรงหน้าคือโต๊ะทำงานและ **สมุดบันทึก (เริ่มเกมที่นี่)**, มองไกลออกไปด้านหน้าคือ **หน้าต่างเมือง (สะท้อนฉากจบล่าสุด)**, หันซ้ายคือ **แผนผังภารกิจ (ปักหมุด 4 จังหวัด)**, หันขวาคือ **ชั้นสะสม (ตราประทับ การ์ด)** (เฟส 1 ใช้งานสมุดบันทึกเริ่มเกม ส่วนหน้าต่างเมือง แผนผังภารกิจ และชั้นสะสมวางโครงไว้ก่อน)

**Place Game:**

```
ServerScriptService/Services: PlayerStateService, GameEntryService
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
| RemoteEvent | PascalCase | ClientReady, StartRequest, RoleOffer, RoleReroll, RoleConfirm, CardOffer, CardPick, TeleportFailed |
| วัตถุในแมพ | ตามชนิด | Spawn_Bangkok, Spawn_Lobby, NPC_Mint, Marker_Q1_Start |

หมายเหตุ: Attribute `Health` ของผู้เล่นเป็นค่าของเกม **ไม่เกี่ยวกับ** `Humanoid.Health` ห้ามผูกกัน และใน Place Game ให้ปิด Health bar เริ่มต้นของ Roblox (`StarterGui:SetCoreGuiEnabled`)

**Constants** (ต้องมีทั้งหมดนี้):

```
FUTURE_START = 50
TIER_GOOD = 65
TIER_MID = 40
MAX_REROLLS = 1
ENABLED_PROVINCES = { "Bangkok" }
ENABLED_JOBS = { "Rider", "Journalist", "Conservationist" }
LOBBY_PLACE_ID = 0      -- เจ้าของโปรเจกต์ใส่หลัง Publish
GAME_PLACE_ID = 0       -- เจ้าของโปรเจกต์ใส่หลัง Publish
TELEPORT_DATA_VERSION = 1
TELEPORT_RETRIES = 1
```

ฟังก์ชันล้วน `GetTierFromValue(value: number): "Good" | "Mid" | "Bad"` อยู่ใน Constants (หรือโมดูลเล็กใน Shared) ใช้ร่วมกันทั้งเซิร์ฟเวอร์และไคลเอนต์ (ไคลเอนต์เรียก GetTier ของ Service ไม่ได้)

**ตรวจรับ:** โครงสร้างตรงตามแผนผังของทั้งสอง Place, Constants ครบ, Shared มาจาก Package เดียว (หรือแหล่งเดียว) ไม่ใช่สำเนาแยก, มีคอมเมนต์สั้นๆ ใน Main อธิบายลำดับการ Start

### 0.3 ทดสอบการเชื่อมต่อกับ Studio

สร้าง Script ชื่อ `Ping` ใน ServerScriptService ที่ `print("PING_OK")` แล้วรันโหมด Play อ่านข้อความจาก Output กลับมาให้ได้ จากนั้นแก้ข้อความเป็น `PING_OK_2` แล้วรันซ้ำเพื่อยืนยันว่าแก้ได้จริง ทำให้ครบทั้ง Place Lobby และ Place Game แล้วลบ Ping ทิ้งเมื่อเสร็จ

**ตรวจรับ:** รายงานว่าใช้ทางไหน (Studio MCP, Rojo หรือคัดลอกวาง) พร้อมข้อจำกัดที่พบ รวมถึงวิธีจัดการสองไฟล์ Place และการแชร์ Shared ถ้าอ่าน Output ไม่ได้ ให้บอกชัดๆ เพื่อเปลี่ยนวิธีรายงานผลทดสอบ

### 0.4 ชุดทดสอบอัตโนมัติ

สร้าง `TestRunner` (ทั้งสอง Place) ที่มีฟังก์ชัน `test(name, fn)` พิมพ์ `PASS: name` หรือ `FAIL: name (เหตุผล)` และสรุปจำนวนท้ายรอบ รันอัตโนมัติเมื่อเป็น Studio เท่านั้น (`RunService:IsStudio()`) ข้อ 1.1 ถึง 1.7 ต้องเพิ่มเทสต์ของตัวเองเข้าไป

ลอจิกที่ต้องเทสต์ให้เขียนเป็นฟังก์ชันล้วนที่ไม่ต้องใช้ `Player` จริง (สร้าง Player ปลอมด้วย `Instance.new` ไม่ได้) เช่น `RollPair`, `BuildTeleportData`, `ValidateTeleportData`, `GetTierFromValue` ส่วนที่ต้องมี Player ให้ใช้ตารางจำลองที่มีเฉพาะฟิลด์ที่ Service ใช้ (เช่น `UserId`)

**ตรวจรับ:** กด Play แล้วเห็นสรุป เช่น `TESTS: 12 passed, 0 failed`

---

## เฟส 1: ระบบแกน

### 1.1 GameData (Shared)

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

**ตรวจรับ:** `validate()` ผ่าน, เทสต์ตรวจว่าทุกการ์ดอ้างอิง jobId ที่มีจริง, ทุกอาชีพใน ENABLED_JOBS มีการ์ดครบ 3 ใบ, ทุกจังหวัดใน ENABLED_PROVINCES มีอยู่ใน Provinces (อาชีพที่ยังไม่เปิดใช้ไม่ต้องมีการ์ด)

### 1.2 PlayerStateService (Place Game)

เก็บสถานะต่อผู้เล่นฝั่งเซิร์ฟเวอร์: Money (ไม่ต่ำกว่า 0), Health (0 ถึง 100), FutureIndex (0 ถึง 100 เริ่มที่ FUTURE_START), ธงเรื่อง (ชุดข้อความ)

ฟังก์ชันที่ต้องมี: `Init(player, jobId)`, `AddMoney(player, delta)`, `AddHealth(player, delta)`, `AddFutureIndex(player, delta)`, `SetFlag(player, flag)`, `HasFlag(player, flag): boolean`, `GetTier(player): "Good" | "Mid" | "Bad"` (ใช้ `GetTierFromValue` จาก Shared), `Reset(player)`

ข้อกำหนด:

- ทุกครั้งที่ค่าตัวเลขเปลี่ยน อัปเดต Attribute บน Player (Money, Health, FutureIndex)
- ธงเรื่องคัดลอกเป็น Attribute `Flag_<NAME>` = true
- ไม่มีลูปลดค่าอัตโนมัติ ไม่ใช้ leaderstats
- Health ถึง 0 ไม่ทำให้ตัวละครตาย (แค่ clamp ที่ 0 และมี BindableEvent `HealthDepleted` ว่างไว้)
- ล้างข้อมูลเมื่อผู้เล่นออก

**ตรวจรับ:** เทสต์ clamp ทุกค่า, เทสต์ `GetTierFromValue` ที่ 64 (Mid), 65 (Good), 39 (Bad), 40 (Mid), เทสต์ธงตั้งแล้วอ่านได้, ตรวจด้วยตาว่าไฟล์นี้ไม่มี `task.spawn`, `while`, `Heartbeat` ที่เปลี่ยนค่าเอง

### 1.3 RoleService (Place Lobby: สุ่มจังหวัดและอาชีพ)

Stage ของผู้เล่นใน Lobby (เก็บเป็น Attribute `Stage`): `Lobby` → `Rolling` → `PickingCard` → `Teleporting` ทุก Remote ต้องตรวจ Stage ถูกต้อง

ลำดับ:

1. ผู้เล่นเข้า Lobby → Stage = `Lobby` ไคลเอนต์โหลดเสร็จแล้วส่ง `ClientReady` (เซิร์ฟเวอร์ไม่ส่งข้อมูลอะไรให้ก่อนได้รับสัญญาณนี้)
2. ผู้เล่นกดสมุดบันทึก (ProximityPrompt) → ส่ง `StartRequest` เซิร์ฟเวอร์ตรวจว่า Stage = `Lobby` และได้รับ `ClientReady` แล้ว จึงเปลี่ยนเป็น `Rolling` และสุ่มคู่ (จังหวัดจาก ENABLED_PROVINCES แบบเท่ากัน, อาชีพจาก ENABLED_JOBS ตาม weight)
3. ส่ง `RoleOffer` { province, job, rerollsLeft }
4. ผู้เล่นกด `RoleReroll` ได้ไม่เกิน MAX_REROLLS ครั้ง ผลใหม่ต้อง **ไม่ซ้ำคู่ที่เคยออกมาแล้วทั้งหมด** (เก็บประวัติคู่ ไม่ใช่แค่คู่ล่าสุด)
5. กด `RoleConfirm` แล้วเซิร์ฟเวอร์ล็อกบทบาท (เก็บในตารางฝั่งเซิร์ฟเวอร์) เปลี่ยน Stage เป็น `PickingCard`

(ใน Lobby ยังไม่ต้อง Init PlayerStateService เพราะสถานะตัวเลขเริ่มที่ Place Game)

ฟังก์ชันสุ่มเป็นฟังก์ชันล้วน: `RollPair(random, excludedPairs): (provinceId, jobId)` ไม่แตะ Player

**ตรวจรับ:** เทสต์ `RollPair` 300 ครั้งต้องไม่ออกนอก ENABLED_*, เทสต์ reroll ครั้งที่ 2 ถูกปฏิเสธ, เทสต์ reroll แล้วไม่ได้คู่ที่เคยออก, เทสต์ Remote ที่ส่งผิด Stage ถูกเมิน (ไม่ error), เทสต์ `StartRequest` ก่อน `ClientReady` ถูกเมิน

### 1.4 ห้องทำงานล็อบบี้ สมุดบันทึก (3×4) และหน้าเปิดสแตมป์สุ่ม 1 ใน 3 (Place Lobby)

ฝั่งไคลเอนต์และห้องทำงานล็อบบี้:

- เมื่อผู้เล่นเข้า Lobby: กล้องอยู่ในมุมมองบุคคลที่ 1 แบบนั่งอยู่กับที่หน้าโต๊ะทำงาน (`Center`) มีลูกศรนำทางจางๆ ซ้าย/ขวา/ล่าง/บน พร้อมแอนิเมชันแพนกล้อง: หันซ้ายดูแผนผังภารกิจ (ปักหมุด 4 จังหวัด), หันขวาดูชั้นสะสม, กดลูกศรล่างเพื่อก้มมองของบนโต๊ะทำงาน (`Desk`)
- เมื่อไคลเอนต์โหลดเสร็จ ส่ง `ClientReady` ไปยังเซิร์ฟเวอร์ครั้งเดียว
- เมื่อกด **สมุดบันทึก (`Notebook`)** บนโต๊ะทำงาน: กล้องซูมเข้าและเปิดหน้า **สมุดบันทึก (`NotebookGui`)** ด้วยแอนิเมชันค่อยๆ กางออกช้าๆ ประกอบด้วย:
  - **หน้าซ้าย:** โปรไฟล์ผู้เล่น (รูปอวาตาร์ ชื่อผู้เล่น) และช่องสะสมเหรียญตรา (6 ช่อง)
  - **หน้าขวา:** ตาราง **3×4 (12 ช่อง)** สำหรับแปะสแตมป์ โดยช่องแรกมีปุ่ม **`+`** สำหรับเริ่มเกม (พร้อมปุ่ม `X` พับปิดสมุดกลับโต๊ะทำงาน)
- เมื่อกดปุ่ม **`+`** ในช่องแรก → ส่ง `StartRequest` → เมื่อรับ `RoleOffer` แสดงหน้า **เปิดสแตมป์เลือกเปิด 1 ใน 3 ดวง** (สแตมป์คว่ำหน้า 3 ดวง แตะเลือกเปิด 1 ดวงเพื่อพลิกแสดงจังหวัดและอาชีพ พร้อมปุ่ม **`X`** กากบาทออกจากหน้าสุ่มกลับไปดูสมุดบันทึกโดยคงผลสุ่มเดิมไว้กันการรีสุ่มฟรี) จากนั้นแสดงคำอธิบาย (`descTh`), ปัญหาหลักของจังหวัด, ปุ่ม "เริ่ม" (ส่ง `RoleConfirm`) และปุ่ม "สุ่มใหม่ (เหลือ N)" (ส่ง `RoleReroll` และซ่อนเมื่อหมดสิทธิ์)

ข้อกำหนด: ปุ่มกดได้บนมือถือ (สูงอย่างน้อย 44 พิกเซล) ห้ามกดซ้ำระหว่างแจก/พลิกสแตมป์ ข้อความต้องแสดงภาษาไทยได้ถูกต้อง ถ้าฟอนต์ที่เลือกแสดงไทยผิด ให้รายงานชื่อฟอนต์ที่ลองและผล ซ่อน CoreGui ที่ไม่เกี่ยวข้องในล็อบบี้

**ตรวจรับ:** ผู้ทดสอบเล่นใน Studio แล้วเริ่มที่มุมโต๊ะทำงาน กดลูกศรหันซ้าย/ขวา/ก้มลงโต๊ะได้ กดสมุดบันทึกเห็นแอนิเมชันกางสมุดช้าๆ เห็นโปรไฟล์ ช่องเหรียญตรา ตารางสแตมป์ 3×4 กด `+` ช่องแรกเปิดหน้าสุ่มสแตมป์ 1 ใน 3 กดกากบาทออกแล้วกลับเข้าต่อได้ กดเปิดสแตมป์ สุ่มใหม่ 1 ครั้ง และกดเริ่มได้

### 1.5 HUD พื้นฐาน (Place Game)

แสดงตลอดการเล่นเมื่อ Stage เป็น Playing: Money (ตัวเลข), Health (แถบ 0 ถึง 100), FutureIndex (แถบพร้อมป้ายระดับ ดี/กลาง/แย่ จาก `GetTierFromValue`) อ่านจาก Attribute ของ Player เมื่อค่าเปลี่ยน ให้แถบเลื่อนอย่างนุ่มนวลและมีตัวเลขส่วนต่างลอยขึ้นสั้นๆ (เช่น +300, -15)

**ตรวจรับ:** ใช้คำสั่งดีบั๊กใน Studio เปลี่ยนค่าแล้ว HUD อัปเดตทันทีและไม่ซ้อนทับกัน คำสั่งดีบั๊กต้องทำงานเฉพาะใน Studio

### 1.6 CardService และหน้าเลือกการ์ด (Place Lobby)

เมื่อ Stage เป็น `PickingCard` เซิร์ฟเวอร์ส่ง `CardOffer` เป็นรายการ cardId ของอาชีพนั้น (สลับลำดับสุ่ม และเก็บรายการที่เสนอไว้ฝั่งเซิร์ฟเวอร์) ไคลเอนต์แสดงการ์ด 3 ใบ: ชื่อ นิสัย (`traitTh`) และป้ายน้ำเสียง (แสดงเป็นข้อความอ่านง่าย เช่น "เสียงชายวัยยี่สิบ ขี้เล่น") ผู้เล่นกดเลือกแล้วส่ง `CardPick` เซิร์ฟเวอร์ตรวจว่า cardId อยู่ในรายการที่เสนอ เก็บการ์ดที่เลือก เปลี่ยน Stage เป็น `Teleporting` แล้วเรียก `StartWorld(player)` (ข้อ 1.7)

**ตรวจรับ:** เทสต์ส่ง cardId ของอาชีพอื่นถูกปฏิเสธ, เทสต์เลือกซ้ำหลังเลือกแล้วถูกเมิน

### 1.7 ย้ายข้ามแมพ: StartWorld และ GameEntryService (Lobby + Game)

**ฝั่ง Lobby: `StartWorld(player)`** (ฟังก์ชันเดียวที่ทำการย้ายทั้งหมด)

1. ตรวจ Stage = `Teleporting` และมีบทบาทกับการ์ดที่ล็อกไว้แล้ว
2. สร้าง payload ด้วย `BuildTeleportData(provinceId, jobId, cardId)` ได้ `{ v = TELEPORT_DATA_VERSION, province, job, cardId }`
3. ถ้าเป็น Studio (`IsStudio()`) ไม่ย้ายจริง ให้ `print` payload และผลการตรวจ `ValidateTeleportData` แล้วจบ
4. ถ้าไม่ใช่ Studio: `TeleportService:ReserveServer(GAME_PLACE_ID)` แล้ว `TeleportAsync` พร้อม `TeleportOptions` (ใส่ `ReservedServerAccessCode` และ `SetTeleportData(payload)`) ทุกการเรียกห่อด้วย `pcall`
5. ถ้าล้มเหลว ลองซ้ำตาม TELEPORT_RETRIES จากนั้นถ้ายังล้มเหลว ให้ `warn` ส่ง `TeleportFailed` (ข้อความไทยจาก GameData) ล้างสถานะบทบาทและกลับ Stage `Lobby` ให้ผู้เล่นเริ่มใหม่ได้ ไม่ error ไม่ทำให้ผู้เล่นค้าง
6. ระหว่างย้าย (Stage `Teleporting`) ไคลเอนต์แสดงหน้าจอ "กำลังสร้างโลกของคุณ..." (ข้อความอยู่ใน GameData)

**ฝั่ง Game: `GameEntryService`**

1. เมื่อผู้เล่นเข้า อ่าน `player:GetJoinData().TeleportData`
2. ตรวจด้วย `ValidateTeleportData(data)`: ต้องเป็นตาราง, `v` ตรงเวอร์ชัน, province อยู่ใน ENABLED_PROVINCES และมีใน GameData, job อยู่ใน ENABLED_JOBS, cardId มีจริงและ `jobId` ของการ์ดตรงกับ job, ทุกฟิลด์เป็นสตริง
3. ถ้าผ่าน: ตั้ง Attribute `Province`, `Job`, `CardId` เรียก `PlayerStateService.Init(player, job)` ตั้ง Stage = `Playing` แล้ววาร์ปไป `Workspace.Zones[provinceId][spawn]` (รอ character โหลดก่อน ถ้าไม่พบให้ `warn` และคงตำแหน่งเดิม ไม่ error) และตั้ง `RespawnLocation` ให้เกิดใหม่ที่จุดนี้เสมอ
4. ถ้าไม่ผ่านหรือไม่มี TeleportData (เช่นเข้า Place Game ตรงๆ): `warn` แล้วส่งผู้เล่นกลับ Lobby ด้วย `TeleportAsync(LOBBY_PLACE_ID)` ใน Studio ให้ใช้ข้อมูลดีบั๊กที่กำหนดไว้ในไฟล์ Debug (ทำงานเฉพาะ Studio) เพื่อให้ทดสอบ Place Game ได้โดยไม่ต้องย้ายจริง

**ตรวจรับ:** เทสต์ `BuildTeleportData` และ `ValidateTeleportData` ครอบคลุม: ข้อมูลถูกต้อง, เวอร์ชันผิด, province ไม่เปิดใช้, job ไม่เปิดใช้, cardId ของอาชีพอื่น, ฟิลด์ขาด, ชนิดผิด (ตัวเลขแทนสตริง), ไม่ใช่ตาราง และหลัง Publish เจ้าของโปรเจกต์ทดสอบย้ายจริงหนึ่งรอบแล้วเห็น HUD ใน Place Game

---

## ลำดับส่งและเกณฑ์ผ่านเฟส

1. 0.1 → 0.3 → 0.4
2. 1.1 → 1.2 → 1.3
3. 1.4 และ 1.6 (UI ใน Lobby)
4. 1.7 (ย้ายข้ามแมพ และจุดเข้า Game)
5. 1.5 (HUD)

**เฟส 1 ผ่านเมื่อ:** เข้าเกมใหม่ทุกครั้งต้องผ่านล็อบบี้ → กดสมุด → วงล้อ → เลือกการ์ด → ย้ายเข้า Place Game → เห็น HUD โดยไม่มี error ใน Output ของทั้งสอง Place และชุดทดสอบผ่านทั้งหมด

## รายงานส่งงาน (แนบทุกครั้ง)

- ข้อที่ทำ Place ที่ทำ และรายการไฟล์ที่สร้างหรือแก้ พร้อมตำแหน่งใน Explorer
- ผลชุดทดสอบ (วางข้อความสรุปจาก Output)
- วิธีทดสอบด้วยมือที่ใช้ และสิ่งที่ยังทำไม่ได้หรือไม่แน่ใจ
- สิ่งที่ตัดสินใจเองนอกเหนือจากสเปก (ถ้ามี)
