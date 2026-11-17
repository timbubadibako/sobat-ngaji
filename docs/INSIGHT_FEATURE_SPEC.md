# Spesifikasi Modul Insight & Analitik Talaqqi (Neo-Glassy Bento & Peta Huruf Hijaiyah)

Dokumen ini mendefinisikan arsitektur analitik, pemetaan data empiris, dan perombakan antarmuka modul **Insight** (`lib/features/insight/`) menjadi **Glassy Analytics Bento** yang interaktif dan berdaya guna tinggi bagi santri.

---

## 1. Transformasi Visual: Dari Tabel Dingin ke "Glassy Analytics Bento"

Layar Insight dirombak dari scaffold aqua lama (`AquaScreenScaffold`) menjadi antarmuka modern **Neo-Glassy** dengan latar belakang `NeoGlassyAmbientBackground`:

```
┌────────────────────────────────────────────────────────┐
│  (Ambient Sky-Cobalt Orbs)                             │
│  INSIGHT TALAQQI                                       │
│  Pantau perkembangan makhraj & konsistensi tilawahmu   │
│                                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │ 🤖 AI Talaqqi Recommendation                     │  │
│  │ Huruf Fokus: ض (Tepi Lidah)                      │  │
│  │ "Skor artikulasimu 54%. Hindari getaran mirip د" │  │
│  │ [ ⚡ Latih Huruf ض Sekarang (2 Menit) ➔ ]        │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  ┌─────────────────────────┬────────────────────────┐  │
│  │ 🔥 Streak & Durasi      │ 📈 Tren Akurasi        │  │
│  │ 5 Hari Beruntun         │ 85% Rata-rata Skor     │  │
│  │ 32 Menit Pekan Ini      │ (+8% dari pekan lalu)  │  │
│  └─────────────────────────┴────────────────────────┘  │
│                                                        │
│  PETA PENGUASAAN 29 HURUF HIJAIYAH (Makhraj Map)       │
│  ┌──────────────────────────────────────────────────┐  │
│  │ [Tenggorokan] [Lidah] [Bibir]                    │  │
│  │ 🟢 ا  🟢 ب  🟢 ت  🟡 ث  🟢 ج  🔴 ح  🟡 خ  ...     │  │
│  │ (Ketuk huruf merah untuk latihan kilat)          │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  KALENDER KEAKTIFAN TALAQQI (Heatmap)                  │
│  ┌──────────────────────────────────────────────────┐  │
│  │ 7 Hari Terakhir & Kalender Bulanan               │  │
│  │ Intensitas menit ngaji & status target harian    │  │
│  └──────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────┘
```

---

## 2. Peta Interaktif 29 Huruf Hijaiyah (Interactive Makhraj Map)

Menggantikan bar vertikal datar menjadi **Peta Huruf Berdasarkan Rumpun Makhraj**:

### A. Rumpun Makhraj Huruf:
1. **Al-Halq (Tenggorokan - 6 Huruf)**:
   - Tenggorokan Bawah: `ء`, `هـ`
   - Tenggorokan Tengah: `ع`, `ح`
   - Tenggorokan Atas: `غ`, `خ`
2. **Al-Lisan (Lidah - 18 Huruf)**:
   - Pangkal Lidah: `ق`, `ك`
   - Tengah Lidah: `ج`, `ش`, `ي`
   - Tepi Lidah: `ض`
   - Ujung Lidah: `ل`, `ن`, `ر`, `ط`, `د`, `ت`, `ص`, `ز`, `س`, `ظ`, `ذ`, `ث`
3. **Asy-Syafatain (Dua Bibir - 4 Huruf)**:
   - `ف`, `ب`, `م`, `و`
4. **Al-Jauf (Rongga Mulut - Huruf Mad)**:
   - `ا`, `و`, `ي`

### B. Indikator Status & Warna Kartu Huruf:
* 🟢 **Hijau (`mastered`, $\ge 80\%$)**: Pelafalan fasih, makhraj dan sifat huruf konsisten tepat.
* 🟡 **Kuning (`developing`, $60\% - 79\%$)**: Kadang tertukar harakat atau panjang mad.
* 🔴 **Merah (`needsPractice`, $< 60\%$)**: Kesalahan makhraj konsonan frekuen (tertukar huruf lain).

### C. Aksi Interaktif (Tap-to-Drill):
* Santri mengetuk chip huruf merah (misal `ض`):
  - Muncul bottom sheet ringkas:
    - Nama makhraj & panduan posisi lidah/bibir.
    - Jumlah kesalahan terdeteksi (misal: *6x keliru pada surah Al-Fatihah & Ad-Dhuha*).
    - Tombol aksi: **\"Mulai In-Card Drill Huruf ض (2 Menit)\"**.

---

## 3. Sinkronisasi Data Tilawah Ganda (Unified Data Ingestion)

Insight secara otomatis mengagregasi data dari dua sumber belajar:
1. **Evaluasi Latihan Per-Ayat (Alur A)**: Sesi rekaman di modul Latihan (`practice_sessions`).
2. **Tilawah Halaman Penuh Mushaf (Alur B)**: Sesi ASR Zipformer 15-baris (`page_sessions`).
   - Setiap kata yang gagal (`page_failed_words`) dengan kategori `makhrajError` otomatis mengekstraksi huruf lemah (`weak_letter`) dan memperbarui matriks penguasaan huruf santri di Insight.

---

## 4. Kalender Keaktifan Talaqqi (Bukan Kotak Datar GitHub)

* Menampilkan status harian yang lebih bermakna bagi santri:
  - **Ikon Api (`🔥`)**: Hari aktif latihan/tilawah.
  - **Durasi Harian**: Menit tilawah tercatat (misal: *15 Menit*).
  - **Target Harian**: Centang emas jika target harian terpenuhi (misal: target 1 halaman / 15 menit).
* Pilihan tampilan: **Mingguan (7 Hari)** atau **Bulanan (30 Hari)**.

---

## 5. Tombol Rekomendasi Cerdas Langsung Aksi (Direct-Action Suggestion)

Kartu rekomendasi AI teratas (`SmartSuggestionCard`) tidak lagi membawa santri ke katalog umum `/practice`, melainkan:
- Tombol: **\"Latih Huruf [X] Sekarang\"**.
- Langsung membuka latihan fokus atau memicu modal In-Card Micro-Drill huruf tersebut secara instan.
