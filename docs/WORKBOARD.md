# กระดานงาน (WORKBOARD) เกมชีวิตคนไทย 2026 ถึง 2046

ไฟล์นี้คือ "ที่นัดพบ" ของทุกคนและทุกเครื่อง วางที่ `docs/WORKBOARD.md` ใน Git แล้ว pull ก่อนเริ่มงานทุกครั้ง

สเปกงานจริงอยู่ที่ `docs/SPEC_PHASE_0_1.md` ไฟล์นี้บอกแค่ว่า **ใครทำข้อไหน ถึงไหนแล้ว และต้องการอะไรจากอีกฝั่ง**

## วิธีใช้ (สำหรับคนและ Antigravity)

**ก่อนเริ่มงาน**
1. `git pull` แล้วอ่านไฟล์นี้ทั้งหมด
2. ตรวจว่าข้อที่จะทำไม่ได้ติดสถานะ "ถูกบล็อก" และไม่มีคนอื่นถือครองอยู่
3. เปลี่ยนสถานะข้อนั้นเป็น `กำลังทำ` ใส่ชื่อเจ้าของและ branch แล้ว commit ไฟล์นี้ก่อนเริ่มเขียนโค้ด

**ระหว่างทำ**
- แก้ได้เฉพาะโฟลเดอร์ที่ตัวเองเป็นเจ้าของ (ดูหัวข้อ "ขอบเขตโฟลเดอร์")
- ถ้าเจอว่าต้องแก้ของคนอื่นหรือ `shared/` ห้ามแก้เอง ให้เขียนลงหัวข้อ "คำขอข้ามฝั่ง" แล้วทำส่วนอื่นต่อ

**เมื่อทำเสร็จ**
1. รันชุดทดสอบให้ผ่านทั้งหมด
2. เปลี่ยนสถานะเป็น `รอตรวจ` แล้วเพิ่มบรรทัดในหัวข้อ "บันทึกความคืบหน้า" (ใหม่สุดอยู่บนสุด)
3. วางรายงานส่งงานตามแบบท้ายสเปกไว้ใน PR หรือไฟล์ `docs/reports/<ข้อ>.md`
4. สถานะ `ผ่าน` ตั้งได้โดยคนตรวจ (Claude หรือเจ้าของโปรเจกต์) เท่านั้น

**ค่าสถานะ:** `ยังไม่เริ่ม` · `ถูกบล็อก` · `กำลังทำ` · `รอตรวจ` · `ต้องแก้` · `ผ่าน`

---

## คนในทีม

| ชื่อ | บทบาท | เครื่อง/Antigravity | โฟลเดอร์ที่ดูแล |
|---|---|---|---|
| (ใส่ชื่อ) | ฐาน + Place Game | เครื่อง 1 | `shared/` และ `game/` |
| (ใส่ชื่อ) | Place Lobby | เครื่อง 2 | `lobby/` |

> หมายเหตุ: `shared/` มีเจ้าของเดียวคือคนที่ดูแลฐาน คนอื่นขอแก้ผ่านหัวข้อ "คำขอข้ามฝั่ง"

---

## ตารางงาน

| ข้อ | งาน | Place | เจ้าของ | สถานะ | Branch | ถูกบล็อกโดย | หมายเหตุ |
|---|---|---|---|---|---|---|---|
| 0.1 | โครงโปรเจกต์และกฎตั้งชื่อ | Shared | เครื่อง 1 | ผ่าน | shared-0.1-1.1 | | ผ่านการตรวจแล้ว |
| 0.3 | ทดสอบการเชื่อมต่อ Studio | ทั้งสอง | เครื่อง 1 | ผ่าน | shared-0.1-1.1 | 0.1 | ผ่านการตรวจแล้ว |
| 0.4 | ชุดทดสอบอัตโนมัติ | ทั้งสอง | เครื่อง 1 | ผ่าน | shared-0.1-1.1 | 0.1 | ผ่านการตรวจแล้ว |
| 1.1 | GameData | Shared | เครื่อง 1 | ผ่าน | shared-0.1-1.1 | 0.1, 0.4 | ผ่านและ merge เข้า main แล้ว |
| 1.2 | PlayerStateService | Game | เครื่อง 1 | ผ่าน | shared-0.1-1.1 | 1.1 | ผ่านการตรวจแล้ว |
| 1.3 | RoleService | Lobby | เครื่อง 2 | ผ่าน | lobby-1.3 | 1.1 | ผ่านและ merge เข้า main แล้ว |
| 1.4 | ห้องล็อบบี้ 1st-Person + สมุดบันทึก 3×4 + สุ่มสแตมป์ 1 ใน 3 | Lobby | เครื่อง 2 | รอตรวจ | lobby-1.4 | 1.3 | กล้อง 4 มุม + แอนิเมชันกางสมุดช้าๆ (โปรไฟล์/เหรียญตรา/ตาราง 3×4 ปุ่ม +) + สุ่มสแตมป์ 1 ใน 3 พร้อมปุ่ม X, 32/32 ผ่าน |
| 1.6 | CardService และหน้าเลือกการ์ด | Lobby | เครื่อง 2 | รอตรวจ | lobby-1.6 | 1.3 | CardService + CardController (สแตมป์ตัวละคร 3 ดวง + ป้ายน้ำเสียงไทย + ปุ่มเริ่มเกม + จอ Teleporting) + 05_CardServiceTest, 38/38 ผ่าน |
| 1.7 | ย้ายข้ามแมพ (StartWorld + GameEntryService) | Lobby+Game | เครื่อง 1+2 | รอตรวจ | teleport-1.7 | 1.2, 1.6 | StartWorld (Lobby 136461124024021) + GameEntryService (Game 78305770491279), Lobby 44/44 + Game 28/28 ผ่าน, รอ Publish ทดสอบวาร์ปจริง |
| 1.5 | HUD พื้นฐาน | Game | | ยังไม่เริ่ม | | 1.2, 1.7 | ปลดล็อกเมื่อ 1.7 ผ่าน |

**จุดนัดรวม:** แยกงานได้เมื่อ 1.1 สถานะเป็น `ผ่าน` และ merge เข้า `main` แล้ว

---

## ขอบเขตโฟลเดอร์

| โฟลเดอร์ | เจ้าของ | คนอื่นแก้ได้ไหม |
|---|---|---|
| `shared/` | คนดูแลฐาน | ไม่ได้ ขอผ่าน "คำขอข้ามฝั่ง" |
| `game/` | คนดูแล Place Game | ไม่ได้ |
| `lobby/` | คนดูแล Place Lobby | ไม่ได้ |
| `docs/WORKBOARD.md` | ทุกคน | ได้ เฉพาะแถวของตัวเองและบันทึกความคืบหน้า |

---

## สัญญากลาง (ห้ามเปลี่ยนโดยไม่แจ้ง)

สองฝั่งทำงานแยกกันได้เพราะตกลงสิ่งเหล่านี้ไว้ตายตัว ถ้าจำเป็นต้องเปลี่ยน ให้เขียนลง "คำขอข้ามฝั่ง" และรอทุกฝั่งรับทราบก่อน

- **Stage (Lobby):** `Lobby` → `Rolling` → `PickingCard` → `Teleporting` · **Stage (Game):** `Playing`
- **Remote ใน Lobby:** `ClientReady`, `StartRequest`, `RoleOffer`, `RoleReroll`, `RoleConfirm`, `CardOffer`, `CardPick`, `TeleportFailed`
- **Attribute บน Player (Game):** `Province`, `Job`, `CardId`, `Money`, `Health`, `FutureIndex`, `Stage`, `Flag_<NAME>`
- **TeleportData:** `{ v = 1, province: string, job: string, cardId: string }`
- **ฟังก์ชันใน Shared ที่อีกฝั่งเรียกใช้:** `GetTierFromValue`, `BuildTeleportData`, `ValidateTeleportData`, ตาราง `GameData`
- **ฟังก์ชันเชื่อมระหว่างข้อ:** `StartWorld(player)` (Lobby เรียกหลัง `CardPick` ผ่าน)

---

## คำขอข้ามฝั่ง

(เพิ่มแถวใหม่ด้านล่าง เจ้าของ `shared/` หรือฝั่งที่ถูกขอ เปลี่ยนสถานะเมื่อรับเรื่อง)

| วันที่ | จาก | ถึง | ขออะไร | เหตุผล | สถานะ |
|---|---|---|---|---|---|
| | | | | | |

---

## ปัญหาที่ค้างอยู่

(สิ่งที่ยังแก้ไม่ได้หรือไม่แน่ใจ เขียนให้พอที่อีกคนอ่านแล้วช่วยต่อได้)

- การย้ายผู้เล่นข้าม Place ด้วย `TeleportService` ทดสอบใน Studio ไม่ได้ ต้องให้เจ้าของโปรเจกต์กด Publish ทั้ง 2 Place (`136461124024021` และ `78305770491279`) แล้วเข้าเล่นผ่าน Roblox Client เพื่อทดสอบการวาร์ปจริง
- โฟลเดอร์ `ReplicatedStorage.Shared` ใน 2 Place ยังซิงก์ด้วยโค้ดชุดเดียวกันจาก `shared/` (ยังไม่ได้แปลงเป็น Roblox Package Link — สามารถทำเพิ่มภายหลังได้)

---

## บันทึกความคืบหน้า (ใหม่สุดอยู่บน)

รูปแบบ: `วันที่ เวลา · ชื่อ · ข้อ · ทำอะไรไปแล้ว · ที่ค้าง`

- `2026-12-13 16:30 · Antigravity (เครื่อง 1+2) · 1.7 · ตั้งค่า LOBBY_PLACE_ID=136461124024021 และ GAME_PLACE_ID=78305770491279 ใน Constants, สร้าง TeleportService_Start (StartWorld + ReserveServer + TeleportAsync + retry + rollback กลับ Lobby + TeleportFailed toast) และแยก lobby/Server/Main ฝั่ง Lobby, สร้าง GameEntryService + DebugEntryConfig + game/Server/Main + ClientMain ปิด Health bar + Workspace.Zones.Bangkok.Spawn_Bangkok ฝั่งผังเมืองกรุงเทพฯ, เพิ่มเทสต์ 06_TeleportStartTest และ 06_GameEntryTest (Lobby 44/44 ผ่าน, Game 28/28 ผ่าน ไม่มี error), บันทึก Studio ทั้ง 2 Place และเขียนรายงาน docs/reports/1.7.md บน branch teleport-1.7 · รอตรวจ, Publish ทั้ง 2 Place ทดสอบวาร์ปจริง แล้วต่อข้อ 1.5 (HUD)`

- `2026-12-13 16:15 · Antigravity (เครื่อง 2) · 1.6 · พัฒนา CardService (สลับลำดับการ์ด 3 ใบด้วยฟังก์ชันล้วน, ตรวจ CardPick ฝั่งเซิร์ฟเวอร์ + debounce + กันเลือกซ้ำ, ล็อก CardId, เปลี่ยน Stage เป็น Teleporting และส่งต่อ StartWorld), สร้าง CardController UI สแตมป์ตัวละคร 3 ดวงพร้อมป้ายน้ำเสียงภาษาไทยจาก GameData.VoiceLabels และปุ่มเริ่มเกม + หน้าจอ Teleporting, เพิ่มเทสต์ 05_CardServiceTest (38/38 ผ่าน ไม่มี error), บันทึก Studio และเขียนรายงาน docs/reports/1.6.md บน branch lobby-1.6 · รอตรวจและเริ่มข้อ 1.7 (เชื่อม StartWorld ย้ายไปแผนผังเมืองกรุงเทพฯ + GameEntryService)`

- `2026-12-13 15:32 · Antigravity (เครื่อง 2) · 1.4 · เพิ่มหน้า 2 ในสมุดบันทึกพร้อมแอนิเมชันพลิกหน้ากระดาษ แสดงสแตมป์ที่ยังไม่ได้ครอบครองแบ่งหมวดอัตโนมัติตามลำดับ จังหวัดที่เปิดใช้งาน (กรุงเทพฯ) -> อาชีพ (ไรเดอร์/นักข่าว/นักอนุรักษ์) -> ชีวิตตัวละคร (3 ดวงต่ออาชีพ รวม 9 ดวง) + จังหวัดเร็วๆ นี้ + ฟังก์ชันล้วน BuildUnownedCatalog() และเทสต์ใน 04_RoleUiTest (32/32 ผ่าน ไม่มี error, บันทึก Studio v24) บน branch lobby-1.4 · รอตรวจและ merge เข้า main แล้วต่อข้อ 1.6`
- `2026-12-13 15:16 · Antigravity (เครื่อง 2) · 1.4 · เพิ่ม NotebookController แอนิเมชันกางสมุดช้าๆ (หน้าซ้าย: โปรไฟล์ผู้เล่น+อวาตาร์+6 ช่องเหรียญตรา, หน้าขวา: ตารางสแตมป์ 3×4 ช่องแรกมีปุ่ม + เริ่มเกม + ปุ่ม X ปิดสมุด), ปรับ RoleController จากไพ่เป็นสแตมป์ 1 ใน 3 ดวงพร้อมปุ่มกากบาท X ออก (กลับไปสมุดโดยคงผลสุ่มเดิมกันรีสุ่มฟรี), อัปเดตข้อความภาษาไทยใน GameData.UiText, ซิงก์ Studio (v22) และทดสอบครบทุกขั้นตอนใน Play Mode (32/32 ผ่าน ไม่มี error) บน branch lobby-1.4 · รอตรวจและ merge เข้า main แล้วต่อข้อ 1.6`
- `2026-12-13 14:58 · Antigravity (เครื่อง 2) · 1.4 · อัปเกรดห้องทำงานล็อบบี้เป็นกล้อง Scriptable 4 มุมมองพร้อมแอนิเมชันแพน/ก้ม (Center/Desk/Left/Right) + ลูกศรจางๆ ซ้าย/ขวา/ล่าง/บน + Parallax เบาๆ + ไฮไลต์และคลิกวัตถุบนโต๊ะ (ก้มมองโต๊ะก่อนแล้วคลิกสมุดบันทึกซูมเข้าเปิดไพ่ 1 ใน 3, โคมไฟเปิด/ปิดได้) + ตกแต่งโต๊ะ/แผนผัง 4 จังหวัด/ชั้นสะสม/หน้าต่างเมือง และทดสอบครบทุกมุมใน Play Mode (32/32 ผ่าน ไม่มี error) บน branch lobby-1.4 · รอตรวจและ merge เข้า main แล้วต่อข้อ 1.6`
- `2026-12-13 14:28 · Antigravity (เครื่อง 2) · 1.4 · อัปเดต 0.1-1.3 เป็นผ่านตามเจ้าของโปรเจกต์, เพิ่มผังห้องทำงานล็อบบี้ 1st-person ลงใน SPEC_PHASE_0_1.md, สร้างห้องทำงาน Workspace.Lobby (Desk/Notebook ProximityPrompt/CityWindow/MissionBoard/CollectionShelf/LobbySeat), สร้าง LobbyController เชื่อม ClientReady/StartRequest/LockFirstPerson, ปรับ RoleController ให้ Modal=true ปลดล็อกเมาส์เปิดไพ่ 1 ใน 3, เพิ่มเทสต์ใน 04_RoleUiTest (32/32 ผ่าน ไม่มี error), บันทึก Studio และเขียนรายงานที่ docs/reports/1.4.md บน branch lobby-1.4 · รอตรวจและ merge เข้า main แล้วต่อข้อ 1.6`
- `2026-12-13 14:15 · Antigravity (เครื่อง 2) · 1.3 · ปรับ RoleService และ 03_RoleServiceTest ตามสเปกฉบับ 2 (Lobby Stage, ClientReady, StartRequest, pure RollPair, เก็บประวัติคู่ทั้งหมด, ลบ PlayerStateService ออก, ไม่อ่าน Stage จาก Attribute, ตรวจ extra args + debounce ต่อผู้เล่น), ซิงก์ Studio และรัน TestRunner ผ่าน 31/31 ไม่มี error, เขียนรายงานที่ docs/reports/1.3.md บน branch lobby-1.3 · รอตรวจและ merge เข้า main (UI เดิมข้อ 1.4 รอปรับส่ง ClientReady/StartRequest)`
- `2026-12-13 13:48 · Antigravity (เครื่อง 1) · 0.1, 1.1 · แก้ตามผลตรวจ: เพิ่ม LOBBY_PLACE_ID/GAME_PLACE_ID/TELEPORT_DATA_VERSION/TELEPORT_RETRIES ใน Constants, ให้ GameData อ้าง TELEPORT_DATA_VERSION จาก Constants, เพิ่มการตรวจ ENABLED_PROVINCES/ENABLED_JOBS ใน BuildTeleportData และ ValidateTeleportData, เพิ่มเทสต์ใน 00_BaseSetupTest และ 01_GameDataTest (รันผ่าน 29/29 ไม่มี error), บันทึก Studio และอัปเดตรายงาน docs/reports/0.1-1.1.md บน branch shared-0.1-1.1 · รอผู้ตรวจตรวจและ merge เข้า main`
- `2026-12-13 13:30 · Antigravity (เครื่อง 1) · 0.1, 0.3, 0.4, 1.1, 1.4 · จัดโครงสร้าง Git (shared/, game/, lobby/, ย้าย AGENTS.md/README.md/.gitignore ไป root), เพิ่ม Remotes ที่ขาด 3 ตัว, เพิ่ม GetTierFromValue + BuildTeleportData/ValidateTeleportData ใน Shared, เปลี่ยน UI 1.4 เป็นเปิดไพ่เลือกเปิด 1 ใน 3, บันทึก Studio (v8), รัน TestRunner ผ่าน 29/29 และสรุปรายงานที่ docs/reports/0.1-1.1.md · เหลือนำเข้า docs/SPEC_PHASE_0_1.md, ยืนยันเครื่อง 2 (0.3), แยก 2 Place ใน Studio และตรวจ/merge 1.1 เข้า main`

---

## ข้อความตั้งต้นสำหรับ Antigravity (คัดลอกไปวาง)

**ตอนเริ่มงานใหม่:**

> อ่าน `docs/SPEC_PHASE_0_1.md` และ `docs/WORKBOARD.md` ทั้งหมด จากนั้นทำข้อ <เลขข้อ> อย่างเดียว ห้ามเริ่มข้ออื่น แก้ได้เฉพาะโฟลเดอร์ `<ชื่อโฟลเดอร์>/` ก่อนเขียนโค้ด ให้อัปเดตแถวของข้อนี้ในตารางงานเป็น `กำลังทำ` ถ้าต้องแก้ไฟล์นอกโฟลเดอร์ ให้เขียนลง "คำขอข้ามฝั่ง" แทน เมื่อเสร็จให้รันชุดทดสอบ อัปเดตสถานะเป็น `รอตรวจ` เพิ่มบันทึกความคืบหน้า และเขียนรายงานส่งงานตามแบบท้ายสเปก

**ตอนกลับมาทำต่อ:**

> `git pull` แล้วอ่าน `docs/WORKBOARD.md` ดูบันทึกความคืบหน้าล่าสุดและ "ปัญหาที่ค้างอยู่" ของข้อ <เลขข้อ> แล้วทำต่อจากจุดที่ค้าง
