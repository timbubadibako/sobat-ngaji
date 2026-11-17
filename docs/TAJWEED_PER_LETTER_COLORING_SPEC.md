# Spesifikasi Pewarnaan Tajwid Per-Huruf & Penghapusan Pop-Up Teori

Dokumen ini mendefinisikan perubahan arsitektur pada modul Mushaf:
1. **Penyederhanaan UX**: Mendeprekasi pop-up teori tajwid (*Floating Word Bubble*) yang dinilai memberatkan pengguna dan terasa setengah matang (*nanggung*).
2. **Fitur Inti Wajib**: Mengimplementasikan **Pewarnaan Hukum Tajwid Otomatis Per-Karakter / Per-Huruf** (seperti standar Mushaf Al-Qur'an Tajwid Kemenag RI / Madinah) **tanpa memutus sambungan kaligrafi (ligatur)** huruf Arab di HarfBuzz Flutter.

---

## 1. Latar Belakang & Keputusan Produk

### A. Deprekasi Pop-Up Edukasi Tajwid (Floating Bubble)
* **Kondisi Sebelumnya**: Setiap kali kata disentuh saat mode baca mandiri, muncul kartu pop-up di bawah yang menampilkan nama teori tajwid (*\"Mad Wajib adalah...\"*, *\"Ghunnah adalah...\"*).
* **Masalah**: Mengganggu aliran membaca (*reading flow*), terkesan kaku seperti buku pelajaran teori anak sekolah, dan terasa *nanggung*.
* **Keputusan**:
  - Hapus pop-up teori tajwid mengambang tersebut.
  - Alihkan fokus sepenuhnya ke **bantuan visual pasif yang intuitif**: teks Al-Qur'an langsung berwarna per-huruf sesuai hukum tajwid secara alami.
  - Interaksi tap kata hanya difokuskan untuk:
    1. Memutar audio qari per-kata (jika diinginkan).
    2. Review talaqqi ASR pasca-tilawah (`WordDetailSheet` komparasi fonem jika ada kesalahan).

---

## 2. Tantangan Tipografi Arab: Ligature Collapse di HarfBuzz

Dalam aksara Arab, hampir seluruh huruf ditulis secara bersambung (*cursive script*). Bentuk sebuah huruf ditentukan oleh posisinya:
* *Isolated* (mandiri)
* *Initial* (di awal kata / setelah huruf yang tidak menyambung ke kiri)
* *Medial* (di tengah kata, menyambung kanan dan kiri)
* *Final* (di akhir kata, menyambung ke kanan)

### Mengapa Pewarnaan Per-Huruf Biasa Bisa Merusak Kaligrafi?
Jika kita memecah kata seperti `كُنتُمْ` secara naif menggunakan `TextSpan` terpisah:
```dart
// PENDEKATAN SALAH:
TextSpan(children: [
  TextSpan(text: 'كُ', style: TextStyle(color: Colors.black)),
  TextSpan(text: 'ن',  style: TextStyle(color: Colors.green)), // Ikhfa
  TextSpan(text: 'تُ', style: TextStyle(color: Colors.green)), // Ikhfa
  TextSpan(text: 'مْ', style: TextStyle(color: Colors.black)),
])
```
Engine teks HarfBuzz di Flutter/Skia memperlakukan setiap `TextSpan` yang berbeda warna sebagai *text shaping run* terpisah. Akibatnya:
* Huruf `ك` mengira ia berada di ujung kata $\rightarrow$ berubah menjadi bentuk *Isolated* atau *Final*.
* Huruf `ن` mengira berdiri sendiri $\rightarrow$ bentuk patah dan terpisah.
* Hasil visual: kata `كُنتُمْ` terputus-putus menjadi potongan patah `كُ ن تُ مْ`. Font kaligrafi LPMQ Isep Misbah menjadi rusak dan cacat.

---

## 3. Solusi Arsitektur: Zero-Width Joiner (ZWJ) & XML Token Splitting

Untuk mewarnai huruf atau pasangan huruf (misal: `ن` dan `ك` pada Ikhfa) tanpa merusak sambungan kaligrafi, sistem menerapkan dua strategi teruji:

### A. Sumber Data Resmi: `text_uthmani_tajweed` (Quran.com v4 API)
Teks Al-Qur'an pada model `QuranWord` sudah memiliki field `textUthmaniTajweed` yang memuat token penanda hukum tajwid per segmen karakter:
```html
<!-- Contoh: مِن كُلِّ -->
مِ<tajweed class=ikhafa>ن كُ</tajweed>لِّ

<!-- Contoh: أَنزَلْنَاهُ -->
أَ<tajweed class=ikhafa>نزَ</tajweed>لْنَاهُ

<!-- Contoh: جَآءَ -->
<tajweed class=madda_obligatory>جَآ</tajweed>ءَ

<!-- Contoh: مِن مَّالِ -->
مِ<tajweed class=idgham_ghunnah>ن مَّ</tajweed>الِ
```

### B. Algoritma Contextual ZWJ Injection (`\u200D`)
Karakter **Zero-Width Joiner (ZWJ / `\u200D`)** adalah karakter tak terlihat dalam standar Unicode yang memerintahkan HarfBuzz untuk memaksa glyph mempertahankan ekor sambungan (*cursive junction*).

#### Aturan Sambung Huruf Arab:
1. **Huruf Non-Connector Kiri (Right-Joining Only)**:
   Huruf yang **tidak bisa** menyambung ke huruf setelahnya:
   `ا` (Alif), `د` (Dal), `ذ` (Dzal), `ر` (Ra), `ز` (Zai), `و` (Waw), `ى` (Alif Maqshurah).
   *Huruf-huruf ini tidak memerlukan ZWJ di sebelah kirinya.*
2. **Huruf Dual-Joining (Menyambung Kanan & Kiri)**:
   Seluruh huruf hijaiyah lainnya: `ب`, `ت`, `ث`, `ج`, `ح`, `خ`, `س`, `ش`, `ص`, `ض`, `ط`, `ظ`, `ع`, `غ`, `ف`, `ق`, `ك`, `ل`, `م`, `ن`, `ه`, `ي`.

#### Aturan Injeksi ZWJ saat Pemotongan `TextSpan`:
Untuk setiap segmen teks berurutan $S_k$:
* **Jika batas potongan berada di tengah sambungan aktif** (yaitu huruf di akhir $S_k$ adalah dual-joining, dan huruf di awal $S_{k+1}$ adalah dual-joining):
  - Tambahkan `\u200D` di **akhir** $S_k$ $\rightarrow$ HarfBuzz merender bentuk *Initial* / *Medial* dengan ekor keluar ke kiri.
  - Tambahkan `\u200D` di **awal** $S_{k+1}$ $\rightarrow$ HarfBuzz merender bentuk *Medial* / *Final* dengan ekor masuk dari kanan.
* **Jika potongan terjadi di spasi antar-kata**: Tidak ada ZWJ yang disisipkan (karena antarkata memang tidak menyambung).

```text
[ Segmen 1: مِ + \u200D ] (Hitam)
       ├── Ekor sambungan tetap keluar ke kiri
[ Segmen 2: \u200D + ن كُ + \u200D ] (Hijau Ikhfa)
       ├── Ekor sambungan menerima dari kanan, lalu meneruskan ke kiri
[ Segmen 3: \u200D + لِّ ] (Hitam)
       └── Ekor sambungan menyambung dari kanan
--------------------------------------------------------
Hasil Visual di Layar:
Teks bersambung sempurna 100% tanpa celah,
tetapi huruf "ن" dan "ك" menyala hijau anggun!
```

---

## 4. Standar Palet Warna Tajwid (Kemenag RI)

Sesuai pedoman tajwid Mushaf Standar Indonesia Kemenag:

| Hukum Tajwid | Huruf Target yang Diwarnai | Kode Warna | Contoh Nyata |
|---|---|---|---|
| **Ikhfa Haqiqi** | Nun sukun / Tanwin + Huruf Ikhfa (15 huruf: ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك) | **Hijau Emerald** (`#16A34A`) | `مِن كُلِّ`, `أَنزَلْنَاهُ`, `كُنتُمْ` |
| **Ghunnah Musyaddadah** | Huruf `نّ` atau `مّ` bertasydid | **Merah Crimson** (`#DC2626`) | `إِنَّ`, `عَمَّ`, `ثُمَّ` |
| **Iqlab** | Tanda Mim kecil `ۢ` + Huruf `ب` | **Magenta Deep** (`#BE185D`) | `مِنۢ بَعْدِ`, `أَنۢبِئْهُم` |
| **Idgham Bighunnah** | Nun sukun / Tanwin + Huruf `ي`, `ن`, `م`, `و` | **Rose Red** (`#E11D48`) | `مَن يَقُولُ`, `مِن مَّالٍ` |
| **Qalqalah** | Huruf sukun `ق`, `ط`, `ب`, `ج`, `د` | **Royal Blue** (`#0284C7`) | `يَجْعَلُونَ`, `مِن قَبْلِ` |
| **Mad Wajib / Jaiz** | Huruf mad (`ا`, `و`, `ي`) dengan tanda maddah layar `ٓ` | **Amber Gold** (`#D97706`) | `جَآءَ`, `بِمَآ أُنزِلَ` |
| **Teks Utsmani Normal** | Seluruh huruf lainnya | **Hitam Pekat** (`#000000`) | Teks umum |

---

## 5. Fitur Toggle & Sembunyikan Warna (Show/Hide Mode Tajwid)

Santri memiliki kendali penuh atas tampilan warna mushaf melalui toggle **`isTajweedAuto`**:

### A. Dua Mode Tampilan Utama:
1. **Mode Tajwid Berwarna (Active / ON)**:
   - Huruf-huruf yang memiliki hukum tajwid otomatis menyala sesuai palet Kemenag di atas (misal: nun dan kaf hijau).
   - Sambungan kaligrafi terjaga 100% mulus berkat injeksi ZWJ.
2. **Mode Mushaf Polos / Utsmani Hitam Murni (Inactive / OFF)**:
   - Seluruh teks Al-Qur'an kembali ke warna **Hitam Pekat Murni (`#000000`)**.
   - Memberikan pengalaman membaca klasik, tenang, bersih, tanpa distraksi visual warna bagi santri yang ingin melatih hafalan atau membaca mandiri secara khusyuk.

### B. Mekanisme Toggle & Kontrol Pengguna:
* **Pengaturan Tampilan (`DisplaySettingsSheet`)**:
  - Sakelar switch: *"Pewarnaan Hukum Tajwid"* $\rightarrow$ Mengaktifkan/menonaktifkan pewarnaan tajwid seketika via `MushafPageController.toggleTajweedAuto()`.
* **Penyimpanan State**:
  - Status toggle disimpan di preferensi lokal (Hive/SharedPreferences) agar pilihan santri (apakah suka mode tajwid berwarna atau mode hitam polos) tetap diingat saat membuka aplikasi kembali.
* **Pembersihan Highlight Evaluasi ASR**:
  - Saat evaluasi tilawah selesai (highlight hijau/kuning/merah aktif), santri dapat menekan tombol **\"Selesai Review\"** (`Icons.clear_rounded`) di bar atas untuk membersihkan seluruh highlight evaluasi dan mengembalikan teks ke mode baca normal.

---

## 6. Rencana Langkah Implementasi

1. **Parser Token Tajwid (`TajweedSpanParser`)**:
   - Menerima `textUthmaniTajweed` (atau fallback heuristic jika XML tidak tersedia).
   - Memecah string menjadi list token `{ text: String, rule: TajweedRule, needsZwjBefore: bool, needsZwjAfter: bool }`.
2. **Update `MushafPageTextView`**:
   - Ganti logika pewarnaan kata penuh pada `isTajweedAuto`:
     - Sebelumnya: `wordColor = TajweedColorizer.detectRule(rawText).color;` (seluruh kata satu warna).
     - Menjadi: Memanggil `TajweedSpanParser.buildSpans(word)` yang menghasilkan deretan `TextSpan` dengan warna spesifik per-huruf + injeksi ZWJ.
3. **Deprekasi Floating Word Bubble di `MushafReaderScreen`**:
   - Hapus pemanggilan `_buildFloatingWordBubble` saat membaca mandiri.
   - Ketuk kata saat membaca mandiri dapat memutar murottal kata langsung (opsional) tanpa memunculkan pop-up teks teori yang mengganggu.
   - Pertahankan `WordDetailSheet` hanya untuk review pasca-tilawah evaluasi ASR.
