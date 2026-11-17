# Spesifikasi Koreksi Tajwid Lintas-Kata, Audio Qari Perbaikan, Kunci Navigasi, & Mode Tablet

Dokumen ini mendefinisikan penanganan teknis untuk evaluasi tajwid antarkata (*cross-word rule*), integrasi audio qari pada lembar koreksi, penguncian navigasi saat mesin ASR aktif, serta rencana tata letak 2 halaman (*book spread*) untuk tablet.

---

## 1. Solusi Evaluasi Tajwid Lintas-Kata (Cross-Word Pairing)

### A. Masalah Linguistik Tajwid
Hukum tajwid nun mati dan tanwin (Ikhfa, Idgham Bighunnah/Bilaghunnah, Iqlab, Idzhar) hampir selalu terjadi pada **pertemuan 2 kata yang berbeda**:
* Kata 1 berakhir nun sukun / tanwin (misal: `مِنْ` atau `عَذَابٌ`).
* Kata 2 berawalan huruf tajwid (misal: `قَبْلِكَ` dengan huruf Qaf, atau `أَلِيمٌ` dengan Hamzah).

Jika santri mengetuk kata kedua saja (`قَبْلِكَ`) atau kata pertama saja (`مِنْ`), evaluasi akan membingungkan jika hanya menampilkan 1 kata terpotong tanpa konteks sebab-akibat hukumnya.

### B. Algoritma Pairing Frasa Tajwid (`TajweedPhraseLinker`)
Setiap kata dalam halaman mushaf yang memiliki keterkaitan hukum tajwid antarkata dihubungkan dengan relasi sepasang (*linked bigram*):

```
[ Kata 1: مِنْ ] ──────── (Relasi Ikhfa) ────────> [ Kata 2: قَبْلِكَ ]
      │                                                   │
      └─────────── Saat salah satu kata di-tap ───────────┘
                                  │
                                  ▼
          Munculkan Modal Koreksi Bersama (2 Kata Sekaligus)
```

1. **Pendeteksian Pasangan**:
   - Jika kata ke-$i$ berakhir nun sukun/tanwin dan kata ke-$(i+1)$ diawali huruf ikhfa/idgham/iqlab:
     - Keduanya diberi metadata `linkedWordLocation: "surah:ayah:word"`.
2. **Perilaku Ketuk (Tap Behavior)**:
   - Santri mengetuk `مِنْ` ATAU mengetuk `قَبْلِكَ` $\rightarrow$ Sheet koreksi otomatis menampilkan **frasa utuh 2 kata**:
     $$\text{مِن قَبْلِكَ}$$
   - Huruf **Nun (`ن`)** dan **Qaf (`ق`)** diwarnai hijau serentak.
   - Penjelasan koreksi: *"Hukum Ikhfa Haqiqi: Nun sukun pada kata 'مِنْ' bertemu huruf Qaf pada 'قَبْلِكَ'. Suara disamarkan ke makhraj Qaf disertai dengung 2 harakat."*

---

## 2. Lembar Koreksi Singkat & Tombol Play Qari Rujukan

Saat santri mengetuk kata merah (*makhrajError*) atau kuning (*tajweedWarn*), muncul modal ringkas tanpa basa-basi:

```
┌────────────────────────────────────────────────────────┐
│  KOREKSI TALAQQI                                  [✕]  │
│                                                        │
│             مِن قَبْلِكَ                              │
│       (Nun & Qaf menyala hijau)                        │
│                                                        │
│  ⚠️ Catatan Perbaikan:                                 │
│  "Dengung Ikhfa belum tertahan 2 harakat, dan makhraj  │
│   huruf Qaf terdengar tipis seperti Kaf."              │
│                                                        │
│  Target:   /min qoblika/                               │
│  Ucapanmu: /min kablika/  (Kecocokan: 64%)             │
│                                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │  ▶  Dengarkan Pelafalan Qari (Syaikh Misyari)    │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  [ Latihan Ulang Frasa Ini ➔ ]                         │
└────────────────────────────────────────────────────────┘
```

### Tombol Play Qari:
* Di dalam modal terdapat tombol besar **\"Dengarkan Pelafalan Qari\"** (`_playAudioUrl`).
* Memutar audio potongan qari resmi (Syaikh Misyari Rasyid) khusus untuk frasa 2 kata / 1 kata tersebut.
* Santri dapat mendengarkan berkali-kali sampai paham letak kesalahannya sebelum mengulang tilawah.

---

## 3. Penguncian Navigasi Ketat (Lock saat Zipformer ASR Aktif)

Untuk mencegah kerusakan buffer audio, memori bocor, atau state desinkronisasi saat inferensi lokal Sherpa-ONNX Zipformer sedang berjalan:

### Aturan Kunci Navigasi:
1. **Swipe Layar Dinonaktifkan Total**:
   - `PageView.physics` disetel mutlak ke `NeverScrollableScrollPhysics()` saat `readingState.isActive == true`.
   - Geser layar ke kiri atau ke kanan tidak akan memindahkan halaman.
2. **Tombol Navigasi Bawah Disabled**:
   - Tombol panah `<` (halaman sebelumnya) dan `>` (halaman selanjutnya) di floating bottom bar disetel menjadi abu-abu redup dan tidak merespons sentuhan.
3. **Penyekatan Keluar Layar (`PopScope`)**:
   - Menekan tombol back fisik HP atau tombol panah kembali di AppBar memicu dialog konfirmasi:
     *\"Batalkan sesi tilawah? Audio dan progres halaman ini akan dibuang.\"*
4. **Safety Timeout Otomatis (Menit ke-05:00)**:
   - Jika santri membaca lebih dari 5 menit atau HP ditinggalkan dalam kondisi merekam, timer otomatis mengeksekusi `readingController.stopReading()`.
   - Menghentikan isolasi mikrofon dan menghasilkan rekapitulasi tilawah dari audio yang sudah masuk.

---

## 4. Desain Mode Tablet: 2 Halaman Berdampingan (Open Book Spread)

Untuk perangkat tablet (iPad, Galaxy Tab, layar $\ge 600\text{ dp}$, atau orientasi Landscape):

```
┌───────────────────────────────┬───────────────────────────────┐
│        HALAMAN GENAP          │        HALAMAN GANJIL         │
│         (Sisi Kiri)           │          (Sisi Kanan)         │
│                               │                               │
│          Halaman 4            │           Halaman 5           │
│         (15 Baris)            │          (15 Baris)           │
│                               │                               │
└───────────────────────────────┴───────────────────────────────┘
```

### Karakteristik Tampilan 2 Halaman:
1. **Menyerupai Mushaf Cetak Asli**:
   - Dua lembaran berhadapan sekaligus (*open book spread*), sangat disukai oleh penghafal Al-Qur'an (huffadz) karena menjaga memori spasial posisi ayat pojok kiri dan kanan.
2. **Kaidah Penomoran**:
   - Sisi Kanan: Halaman Ganjil (misal: Hal 1, 3, 5).
   - Sisi Kiri: Halaman Genap (misal: Hal 2, 4, 6).
3. **Responsivitas**:
   - Handphone Portrait: 1 Halaman fitted slot.
   - Tablet / Handphone Landscape: 2 Halaman berdampingan.
4. **Jadwal Pelaksanaan**:
   - Masuk ke fase optimasi tablet setelah alur tilawah 1 halaman handphone tuntas 100%.
