# Cetak Biru Sistem Desain Neo-Glassy & Standardisasi UI Seluruh Aplikasi

Dokumen ini mendefinisikan pedoman desain **Neo-Glassy (Neo-Studio)** terpadu untuk Sobat Ngaji: palet warna, material glassmorphism, token elevasi, tipografi kaligrafi, serta peta jalan migrasi layar lama (Aqua/Material 3 standar) menuju standar Neo UI yang konsisten 100% di seluruh aplikasi.

---

## 1. Filosofi & Pilar Desain Neo-Glassy

Sobat Ngaji menggunakan identitas visual **Modern Islamic EdTech**: tenang, presisi, berbobot ilmiah (AI talaqqi), namun segar dan berjiwa santai bagi santri modern (Gen-Z & milenial).

```
┌────────────────────────────────────────────────────────────────────────┐
│                        PILAR VISUAL NEO-GLASSY                         │
├────────────────────────────────────────────────────────────────────────┤
│ 1. Light Ambient Glow   : Latar bersih dengan radial orbs bertingkat   │
│ 2. Glassmorphism Halus  : Putih semi-transparan (90–95%) + border putih│
│ 3. Electric Contrast    : Aksen Electric Cobalt (#1A56FF) & Sky Blue   │
│ 4. Authentic Calligraphy: Rasm Utsmani resmi LPMQ Isep Misbah Kemenag  │
│ 5. Bento Grid Layout    : Informasi modular bernapas (bukan list kaku) │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Token Warna & Material Resmi (Design Tokens)

### A. Palet Brand Utama (Neo-Studio)
* **Electric Cobalt (Primary)**: `#1A56FF` / `#1E45FB` (Aksi utama, tombol aktif, kursor tilawah).
* **Deep Cobalt (Brand Dark)**: `#0038E0` / `#0F172A` (Gradien tumpuk, bayangan aksen, teks judul pekat).
* **Sky Blue (Secondary Glow)**: `#38BDF8` (Gradien penyeimbang, ambient glow).
* **Soft Pistachio / Volt Lime (Accent)**: `#A3E635` / `#CDF22B` (Aksen kontras tinggi, pill aktif, highlight prestasi).
* **Surface Background**: `#F1F5F9` (Abu-abu terang sejuk, bukan putih mati `#FFFFFF`).

### B. Material Kartu Glassy (Surface Elevated)
* **Warna Isi Kartu**: `Colors.white.withValues(alpha: 0.92)` s/d `0.96`.
* **Border Garis**: `Colors.white` atau `Color(0xFFE2E8F0)` dengan ketebalan `1.2 – 1.5 dp`.
* **Sudut Melengkung (Border Radius)**:
  - Kartu Hero & Bento: `24 dp`
  - Tombol Kapsul & Filter: `36 dp` (Pill penuh)
  - Badge & Chip: `10 – 14 dp`
* **Sistem Bayangan (Layered Soft Shadow)**:
  - Primary Drop: `Color(0xFF0F172A).withValues(alpha: 0.08)`, blur `20 dp`, offset `(0, 6)`.
  - Ambient Color Glow: `Color(0xFF1A56FF).withValues(alpha: 0.04)`, blur `10 dp`, offset `(0, 2)`.

### C. Latar Belakang Standar (`NeoGlassyAmbientBackground`)
Semua layar menggunakan scaffold dengan ambient orbs seimbang (tanpa blur GPU yang berat):
- Orb Kanan Atas: Sky-Cobalt radial fade (`#38BDF8`).
- Orb Kiri Tengah: Soft Pistachio radial fade (`#A3E635`).
- Orb Kanan Bawah: Soft Violet radial fade (`#8B5CF6`).

---

## 3. Audit Status Layar & Rencana Pembaruan ke Neo UI

Berdasarkan audit antarmuka, terjadi ketimpangan gaya antara layar yang sudah diadopsi dan layar lama:

| Layar / Modul | Status UI Saat Ini | Gaya Visual | Tindakan Pembaruan (Neo Upgrade) |
|---|---|---|---|
| **Splash Screen** | **Neo UI** (Approved) | Ambient orbs, gelombang spectrum neon | Pertahankan. |
| **Login & Register** | **Neo UI** (Approved) | Glassmorphism 3D bertumpuk, animasi teks | Pertahankan. |
| **Home (Atas)** | **Neo UI** (Approved) | Avatar Shod-Nga, headline, 3D Hero fan-out | Pertahankan. |
| **Home (Bawah)** | **Legacy / Dull** | Bar chart abu-abu kaku, card monoton | **Ganti ke Glassy Bento Grid**: AI Coach Capsule + Ring Tilawah + Quick Weak Letters. |
| **Indeks Mushaf** | **Neo UI** (Approved) | Tab rounded, resume card gradien | Perbaiki bug splash tab & pasang 2-kolom Juz bento. |
| **Mushaf Reader** | **Neo UI** (Approved) | Floating dock, 15 baris fitted, cartouche | Integrasikan pewarnaan tajwid per-huruf (ZWJ). |
| **Latihan (Practice List)** | **Legacy (Aqua)** | Scaffold abu-abu biasa, card datar | **Bungkus `NeoGlassyAmbientBackground`**, ubah kartu materi menjadi Glassy Bento, terapkan font LPMQ. |
| **Detail Latihan** | **Legacy (Aqua)** | Font Arab tipis sistem, card polos | Terapkan font resmi **LPMQ Isep Misbah**, kartu glassmorphism, dan tombol start Neo-Cobalt. |
| **Perekaman (Recording)** | **Legacy (Aqua)** | Scaffold aqua lama, panel datar | Bungkus Neo UI, live waveform spectrum neon-cobalt, kartu ayat kaligrafi LPMQ. |
| **Evaluasi Hasil** | **Legacy (Aqua)** | Card skor standar, scaffold aqua | Desain ulang dengan Glassy Score Ring, kartu komparasi audio Neo, dan highlight kata LPMQ. |
| **Insight & Analitik** | **Legacy (Aqua)** | Grafik batang kaku, chart standar | **Transformasi ke Glassy Analytics Bento**: Radar Huruf Hijaiyah hidup, Heatmap modern, AI Smart Guidance. |
| **Profil Santri** | **Legacy (Aqua)** | List tile standar Android | **Ubah ke Glassy Identity Card**: Badge Santri Level (Pemula s/d Mujtahid), ringkasan tilawah, toggle tema. |

---

## 4. Desain Detail Pembaruan Layar Kunci

### A. Modul Latihan: `PracticeScreen` & `PracticeDetailScreen`
```
┌────────────────────────────────────────────────────────┐
│  (Ambient Neo Glow)                                    │
│  LATIHAN TALAQQI                                       │
│  Asah makhraj & tajwid dengan evaluasi AI presisi     │
│                                                        │
│  [ Search Bar Glassy: Cari ayat / surah... ]          │
│                                                        │
│  [ Semua (12) ]  [ Huruf Lemah (3) ]  [ Juz 'Amma (8) ]│
│                                                        │
│  ⭐ FOKUS HARI INI (Micro-Drill Card Glassy)            │
│  ┌──────────────────────────────────────────────────┐  │
│  │ Huruf ض • Tepi Lidah                  [Drill ➔]  │  │
│  │ وَٱلضُّحَىٰ                                        │  │
│  │ (Font LPMQ Isep Misbah 32dp, Hitam Pekat)        │  │
│  │ [ 🎙️ Tahan untuk rekam kilat (3 detik) ]         │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  KATALOG KURASI                                        │
│  ┌───────────────────────────┬──────────────────────┐  │
│  │ Al-Fatihah: 1-7           │ At-Tin: 1-8          │  │
│  │ Makhraj Al-Halq           │ Tajwid Ghunnah       │  │
│  │ Skor: 88%                 │ Belum dicoba         │  │
│  └───────────────────────────┴──────────────────────┘  │
└────────────────────────────────────────────────────────┘
```

### B. Modul Evaluasi: `EvaluationResultScreen`
* Menghapus header dan card abu-abu lama.
* Mengadopsi:
  - **Glassy Score Hero**: Cincin skor animasi melingkar dengan warna dinamis (Hijau $\ge 80$, Cobalt $60-79$, Coral $< 60$).
  - **Ayah Highlight Card**: Menggunakan `InteractiveQuranAyah` dengan font LPMQ Kemenag.
  - **Dual Audio Player**: Dua kartu pill berdampingan: *Dengarkan Rekamanmu* (Cyan) vs *Dengarkan Qari* (Cobalt).
  - **Research Telemetry Bento**: CER, PER, WER, dan Latensi ms dalam chip bento transparan.

---

## 5. Rencana Penerapan Bertahap (Sprint Roadmap)

1. **Sprint 1: Unifikasi Shell & Background**:
   - Ganti seluruh penggunaan `AquaScreenScaffold` pada Practice, Recording, Evaluation, Insight, dan Profile menjadi `NeoGlassyAmbientBackground`.
2. **Sprint 2: Standardisasi Kartu Glassy & Tipografi LPMQ**:
   - Terapkan font `LPMQIsepMisbah` dan styling `AppCard` ber-border putih transparan di seluruh modul Latihan dan Evaluasi.
3. **Sprint 3: Bento Grid Transform**:
   - Implementasikan Bento Grid di Home (area bawah) dan Insight.
4. **Sprint 4: In-Card Micro-Drill Interaction**:
   - Pembuatan komponen kartu drill rekam langsung dengan transisi *flip/morph*.
