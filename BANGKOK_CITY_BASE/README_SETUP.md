# BANGKOK CITY FOUNDATION (BCF) — City Blockout Setup Guide

> **คำเตือน:** สคริปต์นี้สร้างสำหรับรันใน **Place ทดสอบ (`PlaceId == 0`)** เท่านั้น ห้ามรันใน Place โปรเจกต์จริง และการรันซ้ำจะลบและสร้างโฟลเดอร์ `Workspace.BANGKOK_CITY_BASE` ใหม่ทั้งหมด (งานที่แก้ด้วยมือข้างในจะหาย)

---

## 1. ไฟล์ในโฟลเดอร์นี้
- `BCF_CityBlockout.luau` — สคริปต์ Luau ฉบับเต็มสำหรับรันใน Command Bar ของ Roblox Studio
- `README_SETUP.md` — คู่มือวิธีรัน, วิธีตรวจผล และรายการตั้งค่าที่ต้องปรับเอง

---

## 2. วิธีรันใน Roblox Studio (Command Bar)
1. เปิด **Place ทดสอบ** (Place ใหม่ที่ยังไม่ได้ Publish) ใน Roblox Studio
2. เปิดหน้าต่าง **Command Bar** และ **Output** (เมนู `View` → เปิด `Command Bar` และ `Output`)
3. คัดลอกโค้ดทั้งหมดจากไฟล์ `BCF_CityBlockout.luau`
4. วางลงในช่อง **Command Bar** แล้วกด **Enter** (หรือ `Ctrl + Enter`)
5. รอประมาณ 1–2 วินาที แล้วดูสรุปผลในหน้าต่าง **Output**

---

## 3. วิธีตรวจผลแบบสั้น ๆ
- **Output:** เช็กว่า `Total Parts` ไม่เกิน `1500` และขึ้นสถานะ `PASS` รวมถึงไม่มี Error สีแดง
- **Explorer:** ตรวจใต้ `Workspace.BANGKOK_CITY_BASE` ว่ามีครบ 8 โฟลเดอร์ (`01_City_Layout` ถึง `08_Reference`) และทุกวัตถุจัดกลุ่มเป็น `Model` ชื่อขึ้นต้นด้วย `BCF_`
- **คลองและสะพาน (`X = -192`):** บินกล้องไปดูแนวคลองว่าพื้นดินเว้นช่องคลองชัดเจน น้ำอยู่ต่ำกว่าถนน (`Y = -2`), ก้นคลองลึก `Y = -8` ไม่มี Baseplate โผล่บัง และถนนทั้ง 7 เส้นที่ตัดข้ามคลองมีสะพานครบทุกจุด
- **ทางยกระดับ (`Z = -256, Y = 40`):** ตรวจว่าเสาตอม่อแบบ Portal Frame คร่อมถนนรองด้านล่างได้พอดี ไม่ขวางเลนถนนและไม่ปักลงในคลอง
- **โซนทั้ง 6 โซน:** เช็กป้ายชื่อโซนและความสูง/สีอาคารที่แตกต่างกันชัดเจนครบทั้ง 6 โซน (Downtown, Media District, Suburban, Old Community, Industrial, Coastal/ป่าชายเลน)
- **สเกลอ้างอิง:** ตรวจโมเดล `BCF_Ref_ScaleKit_01` ใน `08_Reference` (Grid 4, ประตู 5×8, สูงชั้นละ 12) และกด `Play` เพื่อลองเดินเทียบสเกลตัวละครจริง

---

## 4. รายการสิ่งที่ต้องตั้งค่าเองใน Roblox Studio
สคริปต์ Command Bar จงใจไม่ไปแก้การตั้งค่าหลักของ Place โดยพลการ เพื่อให้ทีมเลือกปรับเองตามมาตรฐานโปรเจกต์:

1. **`Workspace.StreamingEnabled`**
   - แนะนำให้เปิดเป็น **`true`** สำหรับแมพเมืองขนาด `1024 × 1024` (และตั้ง `StreamingMinRadius` ประมาณ `128`, `StreamingTargetRadius` ประมาณ `512`–`768`, `ModelStreamingMode` ของแลนด์มาร์ก/ทางยกระดับเป็น `Persistent` หรือใช้ SLIM/LOD เมื่อเริ่มใส่อาคารจริง)
2. **`SpawnLocation`**
   - ถ้า `SpawnLocation` เดิมอยู่กลางสี่แยก `(0, 0.5, 0)` ให้ย้ายไปไว้บนทางเท้าหรือจัตุรัสที่ปลอดภัยหลังตรวจสอบแล้ว (เช่น ใกล้ `Ref_ScaleKit` ที่ `(44, 1, -44)`)
3. **`Lighting` & บรรยากาศกรุงเทพฯ**
   - ตั้ง `Lighting.Technology = Future` (หรือ `Voxel`/`ShadowMap` ตามสเปกเป้าหมายมือถือ)
   - เพิ่ม `Atmosphere`, `Sky`, `SunRaysEffect`, `ColorCorrectionEffect` สำหรับโทนแสงแดดร้อนชื้นหรือช่วงเย็นของกรุงเทพฯ
4. **Collision Groups & Physics**
   - หากในอนาคตมีระบบรถยนต์/เรือ ให้ตั้ง `CollisionGroups` แยกระหว่างผู้เล่น รถยนต์ และตัวกันตกขอบถนน/คลอง
5. **Save / Version Control**
   - บันทึกไฟล์เป็น `.rbxl` แยกต่างหากสำหรับงาน Blockout ทดสอบ และเมื่อจะเริ่มตกแต่งโมเดลจริง แนะนำให้ย้าย Model ที่แก้เองออกจาก `Workspace.BANGKOK_CITY_BASE` เพื่อป้องกันการถูกลบทับหากมีการรันสคริปต์สร้างผังใหม่
