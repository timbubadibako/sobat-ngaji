# Arsitektur Navigasi 5 Menu (Floating Pill Shell)

Dokumen ini menjadi spesifikasi tunggal arsitektur antarmuka navigasi utama aplikasi Sobat Ngaji. Menetapkan struktur 5 menu bottom navigation, pemetaan rute GoRouter, visual token floating pill bar, dan guardrail transisi state antarlayar.

---

## 1. Struktur 5 Top-Level Destinations

Sobat Ngaji menggunakan layout floating dock horizontal dengan 5 menu utama:

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                 Layar Konten                                    │
│                                                                                  │
│                                                                                  │
│                                                                                  │
│         ┌──────────────────────────────────────────────────────────────┐         │
│         │  (Home)   (Mushaf)   (Latihan)   (Insight)   (Profil)        │         │
│         └──────────────────────────────────────────────────────────────┘         │
└──────────────────────────────────────────────────────────────────────────────────┘
```

| Index | Label UI | Rute GoRouter | Icon (Default / Active) | Deskripsi & Ruang Lingkup |
|---|---|---|---|---|
| **0** | **Home** | `/home` | `home_outlined` / `home_rounded` | Dashboard harian, Daily Qira centerpiece, progress streak, sapaan cerdas AI. |
| **1** | **Mushaf** | `/mushaf` | `menu_book_outlined` / `menu_book_rounded` | Indeks Surah (1–114), Juz (1–30), dan Halaman (1–604). Pintu masuk ke Mushaf Reader 15-baris (Alur B: Tilawah Kontinyu Halaman Penuh On-Device). |
| **2** | **Latihan** | `/practice` | `fitness_center_outlined` / `fitness_center_rounded` atau `play_circle_outline` / `play_circle_rounded` | Katalog latihan per-ayat kurasi dengan materi terarah (Alur A: Evaluasi talaqqi single-ayah via WebSocket/Hybrid). |
| **3** | **Insight** | `/insight` | `insights_outlined` / `insights_rounded` | Analitik mingguan, radar penguasaan huruf hijaiyah, deteksi huruf lemah, dan heatmap keaktifan tilawah. |
| **4** | **Profil** | `/profile` | `person_outline` / `person_rounded` | Profil santri, level belajar, pengaturan audio/murottal, target harian, dan preferensi akun. |

---

## 2. Hirarki Rute & ShellRoute (GoRouter)

Seluruh 5 menu utama dibungkus di dalam `ShellRoute` yang merender `AppShell`:

```text
MaterialApp.router
└── GoRouter
    ├── /splash (NoTransitionPage)
    ├── /login (CustomTransition Auth Slide)
    ├── /signup (CustomTransition Auth Slide)
    ├── /mushaf/reader (Fullscreen Reader, Focus Mode)
    └── ShellRoute (AppShell)
        ├── /home (HomeScreen)
        ├── /mushaf (QuranIndexScreen)
        ├── /practice (PracticeScreen)
        │   └── :practiceId (PracticeDetailScreen)
        ├── /recording/:practiceId (RecordingScreen)
        ├── /evaluation/:resultId (EvaluationResultScreen)
        ├── /insight (InsightScreen)
        └── /profile (ProfileScreen)
```

### Logika Resolusi Indeks Navigasi (`_resolveNavIndex`)
```dart
int _resolveNavIndex(String location) {
  if (location.startsWith('/home')) return 0;
  if (location.startsWith('/mushaf')) return 1;
  if (location.startsWith('/practice') ||
      location.startsWith('/recording') ||
      location.startsWith('/evaluation')) {
    return 2;
  }
  if (location.startsWith('/insight')) return 3;
  if (location.startsWith('/profile')) return 4;
  return 0;
}

const _routes = [
  '/home',
  '/mushaf',
  '/practice',
  '/insight',
  '/profile',
];
```

---

## 3. Spesifikasi Desain & Interaksi Floating Pill Bar

Navigasi dirender sebagai floating overlay mengambang di atas konten (`Stack` + `Positioned` bottom), bukan `Scaffold.bottomNavigationBar` standar, agar konten layar dapat memanjang elegan ke bagian bawah (`extendBody`).

### Token Geometri & Styling
* **Tinggi Bar**: `64 dp`.
* **Margin Bawah**: `SafeArea` minimum `20 dp` dari tepi bawah layar, margin horizontal `AppSpacing.md` (`16 dp`).
* **Padding Internal**: `8 dp`.
* **Border Radius**: `36 dp` (Pill kapsul penuh).
* **Warna Latar**: Putih dengan transparansi tinggi `Colors.white.withValues(alpha: 0.94)`.
* **Border**: Putih solid `1.5 dp` untuk memberi kontras terhadap background surface.
* **Box Shadow**:
  * Drop shadow utama: `Color(0xFF0F172A)` alpha 10%, blur `28 dp`, offset `(0, 10)`.
  * Ambient glow: `Color(0xFF1A56FF)` alpha 5%, blur `14 dp`, offset `(0, 4)`.

### Animasi Expand-on-Active (`_ExpandablePillNavItem`)
* Item yang tidak aktif hanya menampilkan ikon monochrome semi-transparan (`Color(0xFF0F172A)` alpha 45%, size `20 dp`).
* Item aktif memanjang (*expand* secara horizontal) menampilkan ikon putih + label teks tebal:
  * Background item aktif: Brand Blue `Color(0xFF1A56FF)` dengan radius `24 dp`.
  * Padding: horizontal `16 dp` (atau `12 dp` untuk mengakomodasi 5 item dengan seimbang di layar compact).
  * Glow aktif: Brand Blue alpha 35%, blur `14 dp`, offset `(0, 4)`.
  * Durasi animasi: `320 ms` dengan kurva `Curves.easeOutCubic`.
  * Accessibility: Mendukung `MediaQuery.disableAnimationsOf(context)` (durasi seketika jika reduced motion aktif).

---

## 4. Guardrail Transisi & Safety State

1. **Proteksi Sesi Perekaman Aktif**:
   * Jika user sedang merekam audio di Alur A (`RecordingStatus.recording` atau `paused`), perpindahan tab dicegah dan memunculkan dialog konfirmasi pembatalan rekaman.
   * Jika audio sedang di-upload atau diproses AI (`uploading` atau `processing`), tombol tab disabled dengan `SnackBar`: *"Tunggu sampai pemrosesan bacaan selesai."*
2. **Prioritas Gestur Layar**:
   * Gestur horizontal swipe tab dinonaktifkan (`_canSwipeTabs = false`) agar tidak bentrok dengan horizontal swipe kartu Daily Qira di Home, pembatas juz di Mushaf, atau slider audio di Latihan.
3. **Kembalinya Kursor ke Shell**:
   * Saat user berada di dalam sub-layar Latihan (`PracticeDetailScreen`, `RecordingScreen`, atau `EvaluationResultScreen`), tab *Latihan* tetap ditandai aktif (`selectedIndex == 2`).
   * Tombol back hardware atau tombol kembali di AppBar mengembalikan hierarki rute secara teratur tanpa merusak state shell.
