# Spesifikasi Mushaf Offline Total, Terakhir Dibaca vs Bookmark, & Sinkronisasi Murottal

Dokumen ini mendefinisikan keputusan arsitektur data lokal, pemisahan fungsional dua fitur navigasi (Terakhir Dibaca vs Bookmark), serta mekanisme sinkronisasi audio murottal pada modul **Mushaf** Sobat Ngaji.

---

## 1. Arsitektur Offline Total (604 Halaman 15-Baris)

### A. Latar Belakang & Keputusan
* **Keputusan**: Seluruh data teks 604 halaman Al-Qur'an (Rasm Utsmani Standar Kemenag RI / Madinah) disimpan **100% lokal di dalam aplikasi** (*bundled assets*).
* **Eliminasi Network Call**: Tidak ada lagi pemanggilan `https://api.quran.com/api/v4/verses/by_page/$page` saat membaca.
* **Keuntungan**:
  1. **Kecepatan Instan**: Pindah halaman memakan waktu `0 – 5 ms` (tanpa loading spinner / skeleton).
  2. **Zero Quota & Airplane Mode**: Aplikasi berfungsi penuh di pelosok, pesawat, atau masjid tanpa koneksi internet.
  3. **Privasi & Keandalan**: Bebas dari risiko downtime server pihak ketiga atau kuota rate-limit.

### B. Mekanisme Penyimpanan Data
* **Format**: SQLite lokal terindeks (`assets/quran/quran_kemenag_604.db`) atau berkas JSON halaman terkompresi.
* **Ukuran Aset**: ~8 MB (sangat ringan untuk seluruh Al-Qur'an 604 halaman).
* **Skema Data Tiap Kata**:
  ```dart
  class QuranWord {
    final int id;
    final int pageNumber;
    final int lineNumber; // 1 s/d 15
    final String location; // misal "2:17:1"
    final String textUthmani;
    final String? textUthmaniTajweed; // Token hukum tajwid
    final String? audioUrl; // Suara qari per-kata
    final int? audioStartMs; // Timestamp mulai
    final int? audioEndMs;   // Timestamp selesai
  }
  ```

---

## 2. Pemisahan Fungsional: "Terakhir Dibaca" vs "Bookmark"

Kedua fitur ini sering tertukar, namun di Sobat Ngaji diperlakukan sebagai **dua entitas yang berbeda secara fungsional**:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        PERBANDINGAN FITUR                              │
├──────────────────────────────────┬─────────────────────────────────────┤
│ 1. TERAKHIR DIBACA (Auto)        │ 2. BOOKMARK (Manual / User-Action)  │
├──────────────────────────────────┼─────────────────────────────────────┤
│ • Otomatis tersimpan             │ • Manual disimpan oleh santri       │
│ • Hanya 1 pointer aktif          │ • Bisa banyak (multi-penanda)       │
│ • Update setiap ganti halaman    │ • Diberi label kategori & catatan   │
│ • Menghidupkan kartu Resume      │ • Ada menu khusus "Daftar Bookmark" │
│ • Sifat: Riwayat posisi baca     │ • Sifat: Pembatas buku permanen     │
└──────────────────────────────────┴─────────────────────────────────────┘
```

### A. Fitur 1: Terakhir Dibaca (Auto-History)
* **Pemicu**: Setiap kali santri membuka sebuah halaman dan menetap selama $> 3$ detik, `mushafPageController` otomatis menyimpan pointer:
  ```json
  {
    "pageNumber": 4,
    "surahNumber": 2,
    "surahName": "Al-Baqarah",
    "updatedAt": "2026-10-31T10:15:00Z"
  }
  ```
* **Titik Akses**:
  1. **Home Screen**: Kartu *Lanjutkan Tilawah* langsung mengarahkan ke halaman ini.
  2. **Indeks Mushaf (`QuranIndexScreen`)**: Kartu gradien *TERAKHIR DIBACA* ("Terakhir nyampe sini nih, gas lanjutin!").

### B. Fitur 2: Bookmark / Pembatas Buku (Manual Multi-Markah)
* **Pemicu**: Santri mengetuk ikon **Pita Pembatas Buku (Ribbon Icon)** di pojok kanan atas `MushafReaderScreen`.
* **State Ikon**:
  - Belum di-bookmark: Ikon outline (`Icons.bookmark_border_rounded`).
  - Sudah di-bookmark: Ikon solid biru safir (`Icons.bookmark_rounded`).
* **Modal Penandaan Cepat**:
  - Santri bisa memilih label penanda:
    - 🟢 *Target Khatam*
    - 🔵 *Ayat Favorit / Renungan*
    - 🟡 *Hafalan / Muroja'ah*
    - 🟣 *Batas Setoran Guru*
* **Daftar Bookmark**:
  - Diakses dari tab/menu Indeks atau sheet navigasi.
  - Menampilkan daftar kartu bookmark dengan tanggal, nomor halaman, dan surah terkait, dengan opsi hapus/edit.

---

## 3. Arsitektur Audio Murottal Qari (Follow-Along Synchronization)

### A. Target Utama: Opsi B (Sinkronisasi Audio & Kursor Sorot Kata)
* Saat audio qari (Syaikh Misyari Rasyid) berputar:
  - Berdasarkan metadata `audioStartMs` dan `audioEndMs` per kata/ayat.
  - Kursor visual lembut menyorot kata yang sedang dilafalkan qari secara *real-time*.
  - Santri bisa mendengarkan talaqqi qari dengan panduan visual kata per kata.

### B. Fallback Fleksibel: Opsi A (Audio Per-Halaman Penuh)
* Jika halaman tertentu belum memiliki timestamp per-kata:
  - Audio murottal 1 halaman utuh tetap berputar mulus di background (*stream playback* via `just_audio`).
  - Bar audio menampilkan kontrol play/pause, slider durasi, dan kecepatan baca (1.0x, 1.25x).
  - Tidak ada error yang dialami santri.

---

## 4. Spesifikasi Poin Tambahan yang Disepakati

### A. Aksi Ketuk Kata Mandiri (Single Tap)
* Sesuai keputusan sebelumnya (pop-up teori tajwid dihapus):
  - **Saat Membaca Santai**: Mengetuk kata memutar **audio pelafalan kata tersebut** secara instan (berguna jika santri ragu membaca suatu lafaz asing).
  - **Saat Pasca-Tilawah**: Mengetuk kata berwarna kuning/merah membuka **`WordDetailSheet`** untuk melihat koreksi fonem ASR.

### B. Batas Waktu Safety Timeout Tilawah AI (5 Menit)
* Tilawah 1 halaman umumnya selesai dalam 1,5 – 3 menit.
* Jika santri lupa menekan tombol "Berhenti" atau tertidur, rekaman otomatis dihentikan pada menit ke-**05:00**:
  - Mencegah kebocoran memori buffer audio di RAM.
  - Menghemat baterai perangkat.
  - Sistem otomatis mengevaluasi apa yang sudah terbaca sampai batas waktu tersebut.

### C. Tema Kertas Layar (Ramah Mata)
* Tersedia 3 mode warna kertas kanvas di sheet pengaturan:
  1. **Mode Modern (Default)**: Putih bersih (`#FFFFFF`) dengan kontras font hitam pekat.
  2. **Mode Sepia (Kertas Fisik Mushaf)**: Latar krem hangat (`#FDFBF7` / `#F4EFEA`) yang nyaman untuk membaca malam hari tanpa silau.
  3. **Mode Malam (Dark Navy)**: Latar navy pekat (`#0B1220`) dengan font putih/emas untuk tilawah di ruangan gelap.

### D. Teks Arab Murni Tanpa Terjemahan di Kanvas 15-Baris
* Kanvas 15-baris dipertahankan murni kaligrafi Arab Rasm Utsmani (fokus membaca lancar dan hafalan).
* Terjemahan perkata/ayat dialihkan ke modul **Latihan (Practice)** per-ayat.
