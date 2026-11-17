# Spesifikasi Desain Responsif Tablet & Layar Lebar (Tablet Responsive Blueprint)

Dokumen ini mendefinisikan sistem tata letak responsif dinamis (*Adaptive & Responsive Layout*) untuk seluruh modul Sobat Ngaji ketika dijalankan pada perangkat tablet (Android Tablet, iPad), perangkat lipat (*foldable*), serta orientasi mendatar (*landscape*).

---

## 1. Standar Breakpoint Sistem Desain

Mengadopsi standar Material 3 Window Size Classes dengan adaptasi khusus aplikasi Al-Qur'an:

| Kelas Ukuran | Lebar Layar ($W$) | Perangkat Acuan | Perilaku Navigasi & Konten |
|---|---|---|---|
| **Compact** | $W < 600\text{ dp}$ | Smartphone (Portrait) | Single Column vertikal, Floating Pill Bottom Bar |
| **Medium** | $600\text{ dp} \le W < 840\text{ dp}$ | Mini Tablet, Foldable, Smartphone Landscape | 2-Kolom Bento, Floating Pill Dock terpusat (lebar max $520\text{ dp}$) |
| **Expanded** | $W \ge 840\text{ dp}$ | Tablet Standard (10–12 inci), iPad Pro | Dual-Page Spread Mushaf, Master-Detail Practice, Navigation Rail samping / Floating Dock |

---

## 2. Shell Navigasi Adaptif (`AppShell`)

Pada layar tablet, bilah navigasi bawah **dilarang melar penuh** dari ujung kiri ke ujung kanan karena membuat jempol pengguna sulit menjangkau ikon di tengah.

```
[Smartphone: < 600 dp]
┌────────────────────────────────────────┐
│               KONTEN                   │
│                                        │
│      [ 🏠  📖  🎯  📊  👤 ] (Pill Bar) │
└────────────────────────────────────────┘

[Tablet Portrait / Landscape: >= 600 dp]
┌────────────────────────────────────────────────────────┐
│                         KONTEN                         │
│                                                        │
│               Max-Width Terkunci (520 dp)              │
│               ┌────────────────────────┐               │
│               │ 🏠   📖   🎯   📊   👤 │               │
│               └────────────────────────┘               │
└────────────────────────────────────────────────────────┘
```

* **Pusat Gravitasi Terkunci**: Floating pill bar dibatasi `maxWidth: 520.0` dan dipusatkan (`Alignment.bottomCenter`) dengan padding dasar `bottom: 24.0`.
* **Transisi Halus**: Tidak terjadi lonjakan ukuran icon saat orientasi diputar.

---

## 3. Adaptasi Layar per Modul pada Tablet

### A. Home Screen (Beranda)
* **Smartphone**: Header $\rightarrow$ Kartu 3D Fan-out $\rightarrow$ Filter Pills $\rightarrow$ Bento Grid tumpuk 1 kolom.
* **Tablet ($W \ge 600\text{ dp}$)**:
  - **Header**: Tetap di atas dengan padding horizontal lebih lega (`40 dp`).
  - **Area Konten (2 Kolom Seimbang)**:
    - **Kolom Kiri ($50\%$)**: Kartu 3D Fan-out Latihan Hari Ini + Tombol Aksi Cepat.
    - **Kolom Kanan ($50\%$)**: Bento Grid AI Coach Capsule, Cincin Menit Tilawah, dan Rekomendasi Huruf Lemah.

```
┌────────────────────────────────────────────────────────┐
│ [Avatar] Alya Nurul (Mahir • Level 3)      🔥 5 Hari    │
├───────────────────────────┬────────────────────────────┤
│ [KOLOM KIRI: 3D HERO]     │ [KOLOM KANAN: BENTO COACH] │
│ ┌───────────────────────┐ │ ┌────────────────────────┐ │
│ │  Al-Fatihah: 7        │ │ │ AI Coach Summary       │ │
│ │  وَٱلضُّحَىٰ (LPMQ)    │ │ └────────────────────────┘ │
│ │  [ 🎙️ Mulai Latihan ] │ │ ┌───────────┬────────────┐ │
│ └───────────────────────┘ │ │ Menit     │ Huruf      │ │
│                           │ │ Tilawah   │ Lemah: ض   │ │
│                           │ └───────────┴────────────┘ │
└───────────────────────────┴────────────────────────────┘
```

---

### B. Mushaf Reader: Mode 2 Lembar Berdampingan (Open Book Spread)
Fitur unggulan bagi para penghafal Al-Qur'an (*Huffadz*) dan santri di tablet landscape ($W \ge 840\text{ dp}$):

```
┌───────────────────────────────┬───────────────────────────────┐
│        HALAMAN GENAP          │        HALAMAN GANJIL         │
│         (Sisi Kiri)           │          (Sisi Kanan)         │
│                               │                               │
│          Halaman 4            │           Halaman 5           │
│        15 Baris Pojok         │         15 Baris Pojok        │
│                               │                               │
│    [ Ayat 17 - 24 Baqarah ]   │    [ Ayat 25 - 29 Baqarah ]   │
│                               │                               │
└───────────────────────────────┴───────────────────────────────┘
```

1. **Struktur Lembaran Berhadapan**:
   - Sisi Kanan: Halaman Ganjil ($P$).
   - Sisi Kiri: Halaman Genap ($P-1$ atau $P+1$).
2. **ASR Zipformer Kontinu Antar-Lembar**:
   - Ketika santri selesai membaca baris ke-15 halaman kanan, kursor Zipformer otomatis berpindah ke baris ke-1 halaman kiri tanpa jeda koneksi.
3. **Tablet Portrait ($600 \le W < 840\text{ dp}$)**:
   - Menampilkan 1 halaman penuh di tengah dengan margin proporsional (lebar halaman disesuaikan rasio $1 : 1.45$ standar mushaf cetak), menghindari teks melar berlebihan.

---

### C. Modul Latihan: Master-Detail Split View
* **Smartphone**: Daftar katalog $\rightarrow$ Ketuk item $\rightarrow$ Navigasi pindah layar ke `PracticeDetailScreen`.
* **Tablet ($W \ge 720\text{ dp}$)**: **Master-Detail Berdampingan** di satu layar:
  - **Panel Kiri ($38\%$)**: Katalog Latihan (Tab: Huruf Lemah, Kurikulum Level 1-4, Juz 30) + Search Bar.
  - **Panel Kanan ($62\%$)**: Layar Pembahasan Ayat Terpilih (Murottal Qari + Kaligrafi LPMQ + Panel Rekam / In-Card Drill + Audio Komparasi).

```
┌─────────────────────────┬──────────────────────────────┐
│ KATALOG LATIHAN (38%)   │ LEMBAR TALAQQI AKTIF (62%)   │
│ [Search Ayat/Surah...]  │ ┌──────────────────────────┐ │
│                         │ │ Al-Fatihah: 7            │ │
│ ◉ Huruf Lemah: ض (54%)  │ │ صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ    │ │
│   Al-Fatihah: 7         │ │ (LPMQ Isep Misbah 34dp)  │ │
│                         │ └──────────────────────────┘ │
│ ○ Kurikulum Level 1     │ [ 🔊 Audio Qari ] [ 🎙️ Rekam]│
│   Huruf Al-Halq         │                              │
│                         │ [ Waveform Spectrum ]        │
│ ○ Juz 'Amma: An-Nas     │ [ Evaluasi Komparasi Suara ] │
└─────────────────────────┴──────────────────────────────┘
```

---

### D. Layar Evaluasi Hasil (`EvaluationResultScreen`)
* **Smartphone**: Satu kolom panjang dengan vertical scroll.
* **Tablet ($W \ge 600\text{ dp}$)**: **Dual-Column Layout**:
  - **Kolom Kiri ($45\%$)**: Glassy Circular Score Hero + Dual Audio Player (*Dengarkan Suaramu* vs *Dengarkan Qari*).
  - **Kolom Kanan ($55\%$)**: Kartu Teks Arab Kaligrafi LPMQ dengan sorotan kata warna + Kartu Metrik Ilmiah Skripsi (`ResearchMetricsCard`: PER, CER, Levenshtein Distance, Latensi ms).

---

### E. Modul Insight & Analitik (`InsightScreen`)
* **Smartphone**: Tumpukan vertikal kartu.
* **Tablet ($W \ge 600\text{ dp}$)**: **Cockpit Analitik 2 Kolom**:
  - **Kolom Kiri ($40\%$)**: Rekomendasi Cerdas AI + Ringkasan Menit Tilawah + Streak Api.
  - **Kolom Kanan ($60\%$)**: Peta Interaktif 29 Huruf Hijaiyah (Al-Halq, Al-Lisan, Asy-Syafatain) dalam grid lega + Kalender Keaktifan Mingguan/Bulanan (Heatmap).

---

### F. Modul Profil (`ProfileScreen`)
* Pada layar tablet, konten dibungkus dengan `ConstrainedBox(constraints: BoxConstraints(maxWidth: 680))` agar kartu profil tidak melebar secara canggung.
* Layout internal dibagi 2 kolom:
  - Kiri: Kartu Identitas Santri, Avatar Fun-Emoji DiceBear, dan Badge Gelar (`Mubtadi'` s/d `Mutqin`).
  - Kanan: Target Harian, Preferensi Qari, dan Pengaturan Akun.

---

## 4. Komponen Utilitas Responsif (`ResponsiveLayout`)

Sistem menggunakan pembungkus deklaratif ringan di `lib/shared/utils/responsive_layout.dart`:

```dart
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    required this.compact,
    this.medium,
    this.expanded,
    super.key,
  });

  final Widget compact;
  final Widget? medium;
  final Widget? expanded;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600;

  static bool isMedium(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= 600 && width < 840;
  }

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 840;

  static bool isTabletOrLandscape(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 840 && expanded != null) return expanded!;
    if (width >= 600 && medium != null) return medium!;
    return compact;
  }
}
```
