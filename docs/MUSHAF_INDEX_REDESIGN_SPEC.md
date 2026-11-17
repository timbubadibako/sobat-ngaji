# Spesifikasi Redesain & Perbaikan UX Indeks Mushaf (`QuranIndexScreen`)

Dokumen ini mendefinisikan perubahan UX dan perbaikan bug visual pada antarmuka pintu gerbang **Indeks Mushaf** (`lib/features/mushaf/presentation/screens/quran_index_screen.dart`).

---

## 1. Ringkasan Masalah & Solusi

| No | Masalah Saat Ini | Root Cause Teknis | Solusi Target UX & UI |
|---|---|---|---|
| **1** | **Daftar Surah Membanjiri Layar (114 Surah Sekaligus)** | `_buildSurahList` otomatis me-render 114 surah saat search kosong, membebani santri dengan scroll vertikal tak berujung. | Default hanya menampilkan **3 Surah Terakhir Dibaca** (atau surah prioritas santri). Untuk membuka surah lain, santri menggunakan kolom search terpadu. |
| **2** | **Bug Splash Persegi Hitam pada Tab Rounded (Styling Cacat)** | `TabBar` tidak memiliki `splashBorderRadius`, sehingga saat tab di-hold / ditekan lama, ink highlight default Material memercik ke area persegi (*rectangular ink bleed*) melewati sudut radius `10 dp`. | Pasang `splashBorderRadius: BorderRadius.circular(10)`, nonaktifkan `overlayColor` liar (`Colors.transparent`), dan proteksi dengan `ClipRRect(borderRadius: BorderRadius.circular(10))`. |
| **3** | **Pemilihan Juz Kaku & Membosankan** | Daftar Juz hanya berupa 30 list tile vertikal monoton tanpa info nama surah pembuka, rentang surah, atau diferensiasi Juz favorit. | Ubah menjadi **Modern Visual Juz Grid (2 Kolom)** dengan sorotan khusus pada **Juz 30 (Juz 'Amma)**, info surah pembuka, halaman awal, dan jumlah surah. |

---

## 2. Spesifikasi Tab Surah: "3 Surah Terakhir Dibaca + Instant Search"

### Kondisi 1: Kolom Search Kosong (`_searchQuery.isEmpty`)
Antarmuka tidak langsung menampilkan 114 surah, melainkan menyajikan kartu kurasi:

```
┌────────────────────────────────────────────────────────┐
│  SURAH TERAKHIR DIBACA                                 │
│  ┌──────────────────────────────────────────────────┐  │
│  │ (1)  Al-Fatihah • Pembukaan            الفاتحة   │  │
│  │      Hal. 1 • 7 Ayat • Terakhir dibaca 2 jam lalu│  │
│  └──────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────┐  │
│  │ (2)  Al-Baqarah • Sapi Betina            البقرة  │  │
│  │      Hal. 2 • 286 Ayat • Terakhir dibaca kemarin │  │
│  └──────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────┐  │
│  │ (36) Ya-Sin • Yaasiin                        يس  │  │
│  │      Hal. 440 • 83 Ayat • Skor Tilawah: 88%      │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  💡 Cari nama atau nomor surah di atas untuk 111 surah │
│     lainnya (misal: "Al-Kahf", "18", dsb.)             │
└────────────────────────────────────────────────────────┘
```

### Kondisi 2: Kolom Search Berisi Teks (`_searchQuery.isNotEmpty`)
* Seluruh 114 surah difilter secara instan (*live search*).
* Menampilkan daftar surah yang cocok berdasarkan nama latin, nomor surah, arti surah, atau nama Arabnya.
* Jika tidak ada yang cocok: tampilkan empty state ramah santri (*\"Surah tidak ditemukan. Coba ketik nomor halaman atau nama lain.\"*).

---

## 3. Perbaikan Bug Ink Splash TabBar (Zero-Bleed Rounded Tab)

### Analisis Bug:
Saat tab ditekan atau di-hold, Material `InkResponse` menggambar highlight berbentuk kotak tajam ($90^\circ$) di belakang indikator kapsul putih yang memiliki radius $10\text{ dp}$. Tampilan terlihat berantakan ("styling cacat").

### Solusi Kode:
```dart
ClipRRect(
  borderRadius: BorderRadius.circular(12),
  child: TabBar(
    controller: _tabController,
    indicatorSize: TabBarIndicatorSize.tab,
    dividerColor: Colors.transparent,
    splashBorderRadius: BorderRadius.circular(10), // <-- Mencegah splash persegi
    overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
      if (states.contains(WidgetState.pressed) || states.contains(WidgetState.hovered)) {
        return const Color(0xFF1A56FF).withValues(alpha: 0.06); // Halus & presisi
      }
      return Colors.transparent;
    }),
    indicator: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    labelColor: const Color(0xFF1A56FF),
    unselectedLabelColor: const Color(0xFF64748B),
    // ...
  ),
)
```

---

## 4. Redesain Pemilihan Juz yang UX-Friendly (Bento / Grid 2-Kolom)

Daripada scroll 30 baris list tile satu persatu, layout diubah menjadi kartu grid terstruktur:

### A. Sorotan Khusus: Kartu Unggulan Juz 30 (Juz 'Amma)
Diletakkan di bagian paling atas karena merupakan juz paling populer dan paling sering dibaca untuk hafalan maupun latihan talaqqi:
```
┌────────────────────────────────────────────────────────┐
│  ⭐ JUZ FAVORIT                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │ JUZ 30 • JUZ 'AMMA                       عمّ     │  │
│  │ An-Naba' s/d An-Nas • 37 Surah Pendek            │  │
│  │ Hal. 582 - 604 • Paling sering dilatih           │  │
│  │ [ Buka Juz 30 ➔ ]                                │  │
│  └──────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────┘
```

### B. Grid 2 Kolom untuk Seluruh Juz (Juz 1 s/d 30)
Setiap kartu Juz menampilkan:
* **Badge Nomor**: misal `Juz 1`, `Juz 2`.
* **Nama Surah Pembuka**: misal *Al-Fatihah* (Juz 1), *Al-Baqarah:142* (Juz 2).
* **Halaman Awal**: misal *Hal. 1*, *Hal. 22*.
* **Tampilan Compact**: Pas 2 kartu per baris, nyaman dijangkau ibu jari, menghemat ruang layar vertikal hingga 50%.

```
┌───────────────────────────┬───────────────────────────┐
│ [Juz 1]                   │ [Juz 2]                   │
│ Al-Fatihah s/d Al-Baqarah │ Al-Baqarah:142 s/d 252    │
│ Hal. 1                    │ Hal. 22                   │
├───────────────────────────┼───────────────────────────┤
│ [Juz 3]                   │ [Juz 4]                   │
│ Al-Baqarah:253 s/d Ali Im │ Ali 'Imran:92 s/d An-Nisa │
│ Hal. 42                   │ Hal. 62                   │
└───────────────────────────┴───────────────────────────┘
```

---

## 5. Sinkronisasi Data Riwayat 3 Surah Terakhir

Untuk data 3 surah terakhir dibaca:
1. Diambil dari `mushafPageControllerProvider` atau Hive local storage (`last_read_surahs`).
2. Jika santri baru pertama kali membuka aplikasi (fresh install), defaultFallback menampilkan:
   - Surah ke-1: **Al-Fatihah** (Halaman 1)
   - Surah ke-2: **Al-Baqarah** (Halaman 2)
   - Surah ke-36: **Ya-Sin** (Halaman 440) atau **Al-Kahf** (Halaman 293).
