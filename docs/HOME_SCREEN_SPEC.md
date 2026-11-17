# Spesifikasi & Audit Redesain Home Screen (Neo-Glassy AI Companion)

Dokumen ini memetakan evaluasi menyeluruh terhadap Home Screen Sobat Ngaji: elemen yang sudah disetujui (*bagus*), perbaikan fungsional kartu hero (*dinamis*), aktivasi filter pills, serta perombakan total area bawah (statistik & AI insight) agar tidak lagi terasa seperti dashboard admin/finansial yang kaku.

---

## 1. Status & Evaluasi Komponen Home Screen Saat Ini

| Bagian / Komponen | Status Saat Ini | Masalah / Kebutuhan | Solusi Target |
|---|---|---|---|
| **Header & Avatar Box** (`_NeoGlassyHeader`) | **Bagus** (Approved) | Data santri & streak perlu dipastikan selalu reaktif terhadap provider state. | Pertahankan styling Glassmorphism, sambungkan avatar, nama, dan streak badge langsung ke `homeControllerProvider`. |
| **Headline Sapaan** (`_NeoHeadline`) | **Bagus** (Approved) | Transisi teks dinamis sudah berjalan. | Pertahankan micro-interaction teks. |
| **Tombol Filter** (`_FilterPillsRow`) | **Belum Berfungsi** | Hanya mengubah `_selectedFilterIndex` lokal, tidak menyaring kartu di bawahnya. Badge angka hardcoded (`6`, `3`, `3`). | Hubungkan filter ke daftar kartu (`Semua`, `Target Hari Ini`, `Latihan Makhraj`). Badge angka dihitung otomatis dari panjang list hasil filter. |
| **Hero Stacked Cards** (`StackedPracticeCards`) | **Bagus Desainnya**, Belum Dinamis | Tampilan visual 3D fan-out & palet kontras sudah bagus, tapi isi kartu c2–c6 masih hardcoded mock. Tindakan rekaman belum sepenuhnya dinamis. | Ubah data sumber menjadi generator dinamis dari `dailyQira`, `continuePractice`, tilawah halaman terakhir, dan daftar huruf lemah dari `Insight`. Slide-to-record langsung buka audio recorder atau mushaf reader. |
| **Area Bawah: Weekly Snapshot** (`WeeklySnapshotCard`) | **Tidak Bagus** (Dull / Kaku) | Tampilan grafik 7 batang datar di dalam card border abu-abu standar. Terasa seperti dashboard analitik/finance yang dingin. | Ganti dengan **Glassy Progress Bento**: visualisasi circular ring progres harian (menit tilawah vs target) + streak flame hidup. |
| **Area Bawah: Latihan Terakhir** (`ContinuePracticeCard`) | **Redundan & Membosankan** | Informasi duplikat dari kartu hero pertama (`continuePractice`). Mengulang info dan menambah cognitive load. | Hapus / lebur ke dalam kartu hero utama atau ubah menjadi kartu akses cepat **\"Lanjutkan Baca Mushaf\"** (menampilkan nomor halaman & baris terakhir). |
| **Area Bawah: AI Insight** (`AiRecommendationPreview`) | **Kaku / Text-Heavy** | Kotak teks biasa dengan tulisan kecil, kurang mencerminkan kecerdasan AI telemetri talaqqi. | Ganti dengan **AI Talaqqi Coach Capsule**: chip huruf fokus aktif (misal: huruf `ض` & `ح`) dengan tombol cepat drill makhraj 2 menit. |

---

## 2. Arsitektur Filter Pills Dinamis (`_FilterPillsRow`)

Tombol filter horizontal di bawah headline bertugas menyaring kartu yang ditampilkan pada `StackedPracticeCards`:

```
┌────────────────────────────────────────────────────────┐
│  [ Semua (5) ]   [ Target Hari Ini (2) ]   [ Makhraj (3) ]  │
└────────────────────────────────────────────────────────┘
```

### Logika Kategori & Penyaringan:

1. **`Semua`**:
   - Menampilkan seluruh antrean kartu latihan aktif (Daily Qira, Lanjutan Tilawah Halaman Mushaf, dan Latihan Huruf Lemah).
   - Badge: Total seluruh kartu yang tersedia.

2. **`Target Hari Ini`**:
   - Hanya menampilkan:
     - Kartu 1: Daily Qira (Ayat pilihan harian).
     - Kartu 2: Sesi tilawah mushaf halaman target harian (misal: Halaman 1 / halaman terakhir dibaca).
   - Badge: Jumlah target harian (biasanya 2 item).

3. **`Latihan Makhraj`**:
   - Menyaring kartu yang memiliki fokus perbaikan makhraj huruf hijaiyah berdasarkan riwayat evaluasi (huruf pada radar Insight dengan skor $<70\%$, misal `ض`, `ح`, `خ`, `ص`).
   - Badge: Jumlah kartu makhraj yang perlu dilatih.

### Interaksi State:
Saat user mengetuk salah satu pill:
* Indikator pill aktif berpindah dengan animasi warna (Brand Blue `#1A56FF` + glow).
* Kartu di `StackedPracticeCards` berganti secara halus (*cross-fade* atau reset animasi tumpukan ke indeks 0).

---

## 3. Dinamisasi Hero Stacked Cards (`StackedPracticeCards`)

Kartu tumpuk 3D mempertahankan palet kontras tinggi zigzag (Biru $\rightarrow$ Jingga $\rightarrow$ Hijau $\rightarrow$ Pink $\rightarrow$ Ungu), namun isinya dibentuk secara dinamis dari model data:

```
[ Front Card: Lanjutkan Halaman / Daily Qira ]
  ├── Kategori: "TARGET HARI INI" atau "CONTINUE LEARNING"
  ├── Judul: Surah & Ayat / Halaman Mushaf
  ├── Subtitle: Progres terakhir atau estimasi menit
  ├── Chip Fonem: ['ص', 'ڠ', 'ض']
  └── Action: "Geser untuk rekam" (Slide to Record)
        │
        └── (Geser Selesai) ──> Navigasi langsung ke:
              - Jika tipe ayat: `/recording/:practiceId`
              - Jika tipe halaman mushaf: `/mushaf/reader?page=:pageNumber`
```

### Sumber Data Kartu Dinamis:
1. **Slot 1 (Prioritas Utama)**:
   - Jika ada riwayat tilawah halaman mushaf yang belum tuntas $\rightarrow$ Kartu Lanjutkan Halaman Mushaf.
   - Jika tidak ada $\rightarrow$ Kartu Daily Qira rekomendasi AI.
2. **Slot 2**: Latihan ayat terarah dari `continuePractice` (latihan terakhir yang skornya butuh perbaikan).
3. **Slot 3 s/d 5**: Latihan spesifik huruf terlemah dari `letterMastery` (diambil dari Insight).

---

## 4. Redesain Area Bawah: Dari Dashboard Kaku ke "Neo-Glassy AI Companion"

Area di bawah kartu tumpuk dirombak total agar senada dengan estetika modern, tenang, dan premium (tidak seperti dashboard admin keuangan).

### Komposisi Tata Letak Baru (Bento Grid):

```
┌────────────────────────────────────────────────────────────────────────┐
│                        Stacked Practice Cards                          │
│                                                                        │
└────────────────────────────────────────────────────────────────────────┘

┌────────────────────────────────────────────────────────────────────────┐
│  AI Talaqqi Coach (Glassy Card)                                        │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │ (AI Wave Icon)  Fokus Hari Ini: Makhraj Huruf ض                  │  │
│  │ "Artikulasi tepi lidahmu membaik 12%. Jaga agar tidak terdengar  │  │
│  │  seperti huruf د."                                               │  │
│  │  [ Drill Huruf ض (2 Menit) ➔ ]                                    │  │
│  └──────────────────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────────────┘

┌───────────────────────────────────┬────────────────────────────────────┐
│  Tilawah Hari Ini (Glass Bento 1) │  Radar Huruf Perlu Latihan (Bento 2)│
│  ┌─────────────────────────────┐  │  ┌──────────────────────────────┐  │
│  │   (Circular Ring: 75%)      │  │  │  [ض 42%]  [ح 54%]  [خ 61%]    │  │
│  │   15 / 20 Menit Target      │  │  │                              │  │
│  │   🔥 5 Hari Berturut-turut  │  │  │  3 huruf perlu talaqqi ulang │  │
│  └─────────────────────────────┘  │  └──────────────────────────────┘  │
└───────────────────────────────────┴────────────────────────────────────┘
```

### Keunggulan Desain Baru Ini:
1. **Bebas dari UI Admin Slop**:
   - Tidak ada lagi tabel/bar chart abu-abu kaku.
   - Digantikan oleh kartu informatif bernapas (*breathing room*), sudut melengkung `24 dp`, border putih transparan `1.5 dp`, dan subtle drop shadow.
2. **Fokus pada Aksi Talaqqi Nyata**:
   - Memberi tahu santri **apa yang harus dilakukan sekarang** (misal: *Drill Huruf ض*), bukan sekadar menampilkan angka-angka masa lalu.
3. **Konsistensi Visual Ekosistem**:
   - Memakai token warna yang seragam dengan Header: Electric Cobalt (`#1A56FF`), Sky Blue (`#38BDF8`), Soft Mint (`#10B981`), dan Warm Coral (`#F43F5E`) untuk peringatan makhraj.

---

## 5. Rencana Tahapan Implementasi

1. **Tahap 1: Sinkronisasi Model & Repository**:
   - Tambahkan getter/helper di `HomeSummary` untuk menghasilkan list kartu `PracticeCardItem` dinamis dari state yang ada.
2. **Tahap 2: Fungsionalitas Filter Pills**:
   - Update `_FilterPillsRow` agar memicu filter array kartu di `_HomeContentState`.
   - Update badge pill agar mencerminkan `cards.where(...).length`.
3. **Tahap 3: Pembuatan Komponen Bento Bawah**:
   - Buat widget `AiCoachRecommendationCard` (menggantikan `AiRecommendationPreview`).
   - Buat widget `TodayProgressBento` (menggantikan grafik bar kaku `WeeklySnapshotCard`).
   - Buat widget `WeakLettersQuickBento` (menampilkan huruf lemah yang bisa di-tap).
4. **Tahap 4: Review Polish & Verifikasi**:
   - Verifikasi kontras warna, micro-animations, dan responsivitas layout.
