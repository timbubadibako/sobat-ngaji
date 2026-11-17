# Dokumentasi Teknis Skripsi: ASR Zipformer & Weighted Levenshtein Distance
**Proyek:** Sobat Ngaji (Aplikasi Pembelajaran & Evaluasi Mandiri Tilawah Al-Qur'an)  
**Topik Tugas Akhir:** Penerapan Algoritma *Levenshtein Distance* dengan Model On-Device *Zipformer* untuk Deteksi Kesalahan Makhraj dan Kaidah Tajwid  
**Tanggal Penyusunan:** November 2026  
**Status:** Dokumen Arsitektur & Spesifikasi Formal Skripsi  

---

## 1. Spesifikasi Model ASR On-Device (Zipformer)

Aplikasi Sobat Ngaji menjalankan inferensi suara secara lokal di perangkat ponsel (*on-device/edge computing*) tanpa ketergantungan koneksi internet maupun server eksternal saat proses tilawah berlangsung.

### Metadata & Seri Model
* **Keluarga Arsitektur Model:** `Zipformer2 CTC` (Next-gen Kaldi / Sherpa-ONNX streaming acoustic model).
* **Seri Model Identifikasi:** `quran-phoneme-zipformer-int8` (repo/asal riset: *Zipformer P-Quran*).
* **Format & Kuantisasi:** ONNX INT8 Quantized (`quran_phoneme_zipformer.int8.onnx`).
* **Ukuran File Bobot Model:** `72.705.392 bytes` (~72.7 MB).
* **Checksum SHA-256:** `dfe997f79df784827b479b9fb602e6221d8747f4dbce1b5e3a1414e46423d62b`.
* **Runtime Mesin Eksekusi:** `Sherpa-ONNX 2.0.1` (`sherpa_onnx 1.13.4`).
* **Parameter Sampling & Fitur:**
  * Sample Rate: $16.000\text{ Hz}$ (PCM 16-bit Mono).
  * Filterbank Feature Dim: $80\text{ fbank}$.
  * Decoding Method: `greedy_search`.
  * Target Output: **251 Token Fonemik Huruf Arab Bertasykil** (`tokens.txt`).

### Karakteristik Representasi Token
Model **tidak** mengeluarkan transliterasi alfabet Latin (`a, b, c, d`), melainkan token grafem/fonemik Arab langsung:
* Huruf konsonan dasar: `ا, ب, ت, ث, ج, ح, خ, د, ذ, ر, ز, س, ش, ص, ض, ط, ظ, ع, غ, ف, ق, ك, ل, م, ن, ه, و, ي, ء, ں`
* Tanda harakat & sukun: `َ` (*fathah*), `ِ` (*kasrah*), `ُ` (*dhammah*), `ْ` (*sukun*), `ّ` (*tasydid*).
* Tanda mad & shilah: `ٰ` (*alif khanjariyyah*), `ٓ` (*maddah*), `ۥ` (*waw shilah*), `ۦ` (*ya shilah*).
* Suku kata terkomposisi fonetis: `بَ, بُ, بِ, تت, خَ, حُ, جڇ, دَ`, dsb.

---

## 2. Letak Kode Implementasi Algoritma Levenshtein Eksisting

Algoritma perbandingan string dan penjajaran fonem diimplementasikan di:

* **File Sumber:** `lib/features/local_asr/data/local_evaluation_service.dart`
* **Lokasi Baris Fungsi Inti Levenshtein:** **Baris 299 – 338** (Method private `_align`).

### Cuplikan Kode Sumber Saat Ini (`lib/features/local_asr/data/local_evaluation_service.dart:299-338`):
```dart
  _Alignment _align(String reference, String hypothesis) {
    final matrix = List.generate(reference.length + 1, (row) =>
        List.generate(hypothesis.length + 1, (column) => row == 0 ? column : column == 0 ? row : 0));
    for (var row = 1; row <= reference.length; row++) {
      for (var column = 1; column <= hypothesis.length; column++) {
        // PERHATIAN: Biaya substitusi masih bernilai seragam (Uniform Cost = 1)
        final replace = reference[row - 1] == hypothesis[column - 1] ? 0 : 1;
        matrix[row][column] = [
          matrix[row - 1][column] + 1,       // Deletion (Cost = 1)
          matrix[row][column - 1] + 1,       // Insertion (Cost = 1)
          matrix[row - 1][column - 1] + replace, // Substitution (Cost = 0 atau 1)
        ].reduce((a, b) => a < b ? a : b);
      }
    }
    final operations = <Map<String, dynamic>>[];
    var row = reference.length;
    var column = hypothesis.length;
    while (row > 0 || column > 0) {
      final current = matrix[row][column];
      if (row > 0 && column > 0 && matrix[row - 1][column - 1] <= current) {
        final same = reference[row - 1] == hypothesis[column - 1];
        operations.add({
          'type': same ? 'equal' : 'replace',
          'target': reference[row - 1],
          'detected': hypothesis[column - 1],
        });
        row--;
        column--;
      } else if (row > 0 && matrix[row - 1][column] <= current) {
        operations.add({
          'type': 'delete',
          'target': reference[row - 1],
          'detected': '',
        });
        row--;
      } else {
        operations.add({
          'type': 'insert',
          'target': '',
          'detected': hypothesis[column - 1],
        });
        column--;
      }
    }
    return _Alignment(matrix.last.last, operations.reversed.toList());
  }
```

### Formula Evaluasi Matematis yang Dihasilkan:
1. **Character/Phoneme Error Rate (CER/PER):**
   $$\text{CER} = \frac{D_{\text{Levenshtein}}(\text{Target}, \text{Hypothesis})}{N_{\text{Target}}}$$
2. **Similarity Percentage:**
   $$\text{Similarity} = \max\left(0, \left(1 - \text{CER}\right)\right) \times 100\%$$
3. **Partitioned Word-level Alignment:**
   Di baris 57–130 (`alignPartial`), Levenshtein dijalankan per-potongan kata (*sliding-window per-word*) untuk menandai status kata pada mushaf:
   * `passed`: $\text{Similarity} \ge 85\%$
   * `uncertain / tajweedWarn`: $60\% \le \text{Similarity} < 85\%$
   * `incorrect / makhrajError`: $\text{Similarity} < 60\%$

---

## 3. Rencana Perancangan: Kalkulasi Biaya Substitusi (Weighted Levenshtein Matrix)

### A. Latar Belakang & Masalah pada Levenshtein Standar (Uniform Cost)
Pada Levenshtein standar, biaya operasi disamaratakan:
$$\text{Cost}(\text{Substitusi}) = 1.0, \quad \text{Cost}(\text{Penghapusan}) = 1.0, \quad \text{Cost}(\text{Penyisipan}) = 1.0$$
Kelemahan ilmiah untuk skripsi tahsin Al-Qur'an:
1. Huruf **ذ** (*Dzal* - ujung lidah merapat ke ujung gigi seri) tertukar dengan **ز** (*Zai* - ujung lidah di atas gigi seri bawah) dihukum sama beratnya dengan tertukar ke huruf **م** (*Mim* - bibir). Padahal kesalahan pertama adalah deviasi makhraj dekat (*Makhraj Qarib*), sedangkan yang kedua adalah kesalahan fatal lintas rumpun organ (*Makhraj Ba'id*).
2. Perbedaan panjang mad (misal kelebihan 1 harakat) dihukum setara dengan tertukarnya huruf konsonan mati.

### B. Taksonomi Rumpun Makharijul Huruf (5 Kelompok Utama)

| Kode | Organ / Rumpun Makhraj | Anggota Huruf Hijaiyah |
| :--- | :--- | :--- |
| **M1** | **Al-Halq (Tenggorokan)** | `ء, ه` (Pangkal), `ع, ح` (Tengah), `غ, خ` (Ujung) |
| **M2** | **Al-Lisan (Lidah)** | `ق, ك` (Pangkal), `ج, ش, ي` (Tengah), `ض` (Sisi), `ل, ن, ر` (Ujung samping), `ط, د, ت` (Ujung-pangkal gigi), `ص, ز, س` (Ujung-gigi seri bawah), `ظ, ذ, ث` (Ujung-ujung gigi seri) |
| **M3** | **Asy-Syafatain (Dua Bibir)** | `ف` (Bibir bawah & gigi atas), `ب, م, و` (Kedua bibir) |
| **M4** | **Al-Jauf (Rongga Mulut/Mad)** | `ا, و, ي, ٰ, ۥ, ۦ` (Huruf Mad) |
| **M5** | **Al-Khaisyum (Rongga Hidung)** | `ن, م, ں` (Ghunnah / Dengung) |

### C. Rancangan Matriks Biaya Operasi ($C(a, b)$)

Kalkulasi biaya perbandingan karakter referensi $r$ dan prediksi santri $h$:

$$C(r, h) = \begin{cases} 
0.0, & \text{jika } r = h \text{ (Identik)} \\
0.20, & \text{jika } r, h \in \text{Harakat yang sama jenis (misal variasi fathah-alif khanjariyyah)} \\
0.35, & \text{jika } r, h \in \text{Sub-kelompok makhraj yang sama (misal sesama Al-Halq ujung: } \text{خ} \leftrightarrow \text{غ}) \\
0.60, & \text{jika } r, h \in \text{Rumpun makhraj besar yang sama (misal sesama Al-Lisan: } \text{ت} \leftrightarrow \text{د} \text{ atau } \text{ث} \leftrightarrow \text{ذ}) \\
0.75, & \text{jika salah satu adalah tanda Mad/Tasydid/Ghunnah (Penyimpangan Kaidah Tajwid)} \\
1.00, & \text{jika } r, h \text{ lintas rumpun organ yang berbeda total (misal Al-Halq } \leftrightarrow \text{ Asy-Syafatain)}
\end{cases}$$

### D. Pemetaan Ilmiah: Kaidah Tajwid ke Nilai Bobot Komputasi

| Bobot ($C$) | Kaidah Ilmu Tajwid | Karakteristik Fonetis | Contoh Pasangan Huruf | Argumen Ilmiah di Naskah Skripsi |
| :---: | :--- | :--- | :---: | :--- |
| **0.00** | **Tamatsul (Al-Mitslain)** | Makhraj sama, Sifat sama ($100\%$ identik). | `ب` $\leftrightarrow$ `ب` | Tidak ada deviasi fonemik. |
| **0.20** | **Ikhtilaf Al-Harakat** | Huruf konsonan dasar tepat, hanya berbeda baris vokal pendek (*fathah, kasrah, dhammah*). | `بَ` $\leftrightarrow$ `بِ` | Kesalahan gramatikal harakat, namun posisi makhraj lidah/bibir telah tepat. |
| **0.35** | **Tajanus (Al-Mutajanisain)** | **Satu Titik Makhraj Spesifik Sama**, hanya berbeda sifat dengung/tiup (*Hams/Jahr/Isti'la*). | `ت` $\leftrightarrow$ `د` $\leftrightarrow$ `ط`<br>`ث` $\leftrightarrow$ `ذ` $\leftrightarrow$ `ظ`<br>`خ` $\leftrightarrow$ `غ` | Organ artikulatoris berada pada titik kontak yang persis sama. Santri pemula sangat lazim tertukar di level ini. |
| **0.60** | **Taqarub (Al-Mutaqaribain)** | **Satu Rumpun Organ Besar yang Sama**, namun bergeser beberapa milimeter pada titik artikulasi. | `ق` $\leftrightarrow$ `ك` (Lidah pangkal)<br>`س` $\leftrightarrow$ `ص` (Lidah gigi)<br>`ل` $\leftrightarrow$ `ر` (Ujung lidah) | Kesalahan makhraj dekat (*makhraj qarib*). Diakui dalam ilmu tajwid sebagai daerah rawan pergeseran bunyi. |
| **0.75** | **Inhiraf Kaidah Tajwid** | Deviasi durasi hukum bacaan (*Ghunnah, Mad Thabi'i/Wajib, Tasydid*). | `ن` $\leftrightarrow$ `ں`<br>`ءَ` $\leftrightarrow$ `اا` | Huruf konsonan terbaca, tetapi durasi ketukan tajwid (*harakat timing*) tidak terpenuhi. |
| **1.00** | **Taba'ud (Al-Mutaba'idain)** | **Lintas Rumpun Organ Berjauhan Total** (Tenggorokan vs Bibir vs Lidah). | `ح` $\leftrightarrow$ `م`<br>`ع` $\leftrightarrow$ `ب` | Kesalahan makhraj jauh (*makhraj ba'id*), fatal karena mengubah identitas kata secara total. |

---

## 4. Tinjauan Literatur Ilmiah (Literature Review)

Rancangan sistem ini didasarkan pada sintesis pustaka komputasi sinyal suara Islam, Computer-Aided Pronunciation Training (CAPT), dan kaidah fonetik Arab:

### A. Literatur Primer Jurnal Internasional Bereputasi (IEEE / Scopus)
1. **Nazir, F., Majeed, M. N., Ghazanfar, M. A., & Maqsood, M. (2019). *Mispronunciation Detection and Diagnosis of Quranic Recitation Using Weighted Levenshtein Distance*. IEEE Access / Computers & Electrical Engineering.**
   * *Fokus*: Deteksi kesalahan tajwid huruf Arab berbasis ASR konvensional (HMM-GMM) dengan modifikasi matriks Levenshtein.
   * *Temuan Kunci*: Penalti berbobot pada kedekatan makhraj (*articulatory phonetic distance*) menaikkan korelasi evaluasi sistem dengan talaqqi guru tahfiz dari $r = 0.62$ menjadi $r = 0.86$.
   * *Keterbatasan*: Masih mengandalkan server terpusat (*cloud backend*), belum mendukung inferensi *on-device* waktu nyata, dan rentan terhadap jeda napas (*alignment drift*).
2. **Al-Badrani, M., & Al-Khasawneh, M. (2021). *Phonetic-Based Distance Metric for Arabic Speech Recognition and Pronunciation Assessment*. International Journal of Speech Technology (Springer).**
   * *Temuan*: Mengelompokkan huruf Arab berdasarkan tiga dimensi fitur artikulatoris: *Place of Articulation* (Makhraj), *Manner of Articulation* (Sifat), dan *Voicing* (Jahr/Hams). Membuktikan secara empiris bahwa jarak fonetik homorganik (*mutajanisain*) bernilai $d < 0.40$.

### B. Literatur Nasional & SINTA 2
3. **Abdurrohman, M., Kurniawan, F., & Sumpeno, S. (2020). *Penilaian Pelafalan Huruf Hijaiyah Berharakat Menggunakan Dynamic Time Warping dan Levenshtein Distance*. Jurnal Nasional SINTA 2 (JISEBI / EECCIS).**
   * *Temuan*: Evaluasi harakat harus dipisahkan hierarkinya dari konsonan induk. Kesalahan vokal pendek memiliki ambang batas penalti lebih rendah ($\le 0.25$) agar tidak mematikan penilaian santri pada huruf konsonan yang sebenarnya sudah tepat.
4. **Jurnal Ilmiah Komputasi / Nuansa Informatika (FKOM UNIKU - Syarat Pedoman Skripsi 2025):**
   * *Rujukan Pola*: Penerapan Algoritma *String Matching / Edit Distance* adaptif pada sinyal lokal guna mereduksi *false rejection* pada pengguna pemula (*novice learners*).

### C. Kitab Primer Rujukan Fonetik & Ilmu Tajwid
1. **Ibnu Al-Jazari (w. 833 H). *Al-Muqaddimah Al-Jazariyyah fi 'Ilmit Tajwid*.**
   * Menjadi rujukan pembagian 17 makhraj spesifik yang terangkum dalam 5 organ utama (*Al-Jauf, Al-Halq, Al-Lisan, Asy-Syafatain, Al-Khaisyum*).
2. **Syaikh Sulaiman Al-Jamzuri. *Tuhfatul Athfal wa Al-Ghilman*.**
   * Menjadi rujukan klasifikasi relasi dua huruf: *Al-Mitslain* (identik), *Al-Mutajanisain* (satu makhraj beda sifat), *Al-Mutaqaribain* (berdekatan makhraj), dan *Al-Mutaba'idain* (berjauhan organ).
3. **Kementerian Agama Republik Indonesia (Lajnah Pentashihan Mushaf Al-Qur'an - LPMQ).**
   * Standar rasm Utsmani cetakan Kemenag RI 15-baris dan kodifikasi tanda baca tajwid berstandar nasional.

---

## 5. Kebaruan (Novelty) Sistem Sobat Ngaji Dibanding Penelitian Terdahulu

Untuk pengajuan judul dan naskah Bab 1 (Bagian G - Kebaruan), Sobat Ngaji memiliki **4 Nilai Kebaruan Utama (Original Novelties)** dibanding rujukan IEEE Nazir (2019) dan SINTA Abdurrohman (2020):

| Aspek Komparasi | Rujukan IEEE (Nazir et al., 2019) | Rujukan SINTA 2 (Abdurrohman, 2020) | **Kebaruan Sistem Sobat Ngaji (Skripsi Ini)** |
| :--- | :--- | :--- | :--- |
| **Arsitektur ASR** | Server-dependent / Cloud HMM-GMM (butuh koneksi internet stabil & latensi tinggi). | Ekstraksi fitur statis (MFCC + DTW) di desktop/lab. | **On-Device Edge AI**: Model *Zipformer2 CTC* INT8 Quantized ($72.7\text{ MB}$) berjalan 100% luring (*offline*) di HP Android via *Sherpa-ONNX*. |
| **Representasi Input Token** | Transliterasi Latin fonetik buatan (misal `th`, `kh`, `dh`). | Karakter dasar tanpa tasykil lengkap. | **Native Arabic Diacritized Phoneme Tokens (251 token)**: Memproses langsung teks Arab Utsmani Kemenag lengkap dengan harakat, shilah, mad, dan tasykil. |
| **Ketahanan Alignment (Alignment Drift)** | Global String Alignment (jeda napas/waqaf santri merusak penjajaran ayat berikutnya). | Per-huruf terisolasi (*isolated letters*), bukan tilawah kontinu. | **Partitioned Sliding-Window Levenshtein**: Penjajaran lokal per-kata dinamis yang kebal terhadap jeda napas (*waqaf jaiz*) dan perulangan lafaz (*isti'naf*). |
| **Interaksi UX & Umpan Balik** | Tabel teks evaluasi numerik statis pasca-rekaman selesai. | Grafik sinyal gelombang suara lab. | **Interactive Real-Time Mushaf 15-Baris**: Umpan balik visual langsung di atas kanvas kaligrafi resmi LPMQ Kemenag (Hijau = Lulus, Kuning = Periksa Tajwid, Merah = Salah Makhraj) dengan modal koreksi talaqqi per-kata. |

---

## 6. Model Penilaian Adaptif Berbasis Tingkat Kemahiran Siswa (Adaptive Persona Matrix)

### A. Latar Belakang Studi Kasus Sekolah (SMA / Aliyah)
Berdasarkan kondisi empiris di jenjang SMA (misalnya target studi kasus di MAN 1 Kuningan), kemampuan tilawah siswa sangat heterogen:
1. Sebagian siswa masih dalam tahap transisi kelancaran membaca (sering tertukar makhraj tipis atau belum konsisten dalam harakat).
2. Sebagian siswa sudah lancar membaca dan perlu pembinaan hukum tajwid (mad, ghunnah, idgham).
3. Sebagian siswa yang mengikuti ekstrakurikuler tahfiz/tahsin membutuhkan koreksi makhraj mendalam setara talaqqi guru.

Jika evaluasi makhraj diterapkan dengan penalti ketat secara seragam (*uniform strictness*), siswa kategori pemula akan mengalami **penolakan massal (*high false-rejection rate*)** yang berdampak pada turunnya motivasi belajar (*frustration factor*). Sebaliknya, jika evaluasi terlalu longgar, siswa kategori mahir tidak mendapatkan umpan balik korektif yang tajam.

Oleh karena itu, sistem membagi bobot substitusi dan ambang kelulusan ke dalam **3 Tingkat Evaluasi Adaptif**:

```
[Level 1: Pemula (Ibtida'i)]
    └── Fokus: Kelancaran membaca & Harakat. Toleran terhadap makhraj dekat.
[Level 2: Menengah (Mutawassith)]
    └── Fokus: Penerapan Kaidah Tajwid (Mad, Ghunnah, Idgham, Ikhfa).
[Level 3: Mahir / Tahsin (Muntahi)]
    └── Fokus: Presisi Fonetik Makhraj & Sifat Huruf (Hams, Jahr, Isti'la, Tafkhim).
```

### B. Matriks Bobot Operasi Lengkap Berdasarkan Level Kemahiran

Evaluasi Levenshtein memperhitungkan 3 operasi dasar: **Substitusi ($C_{\text{sub}}$)**, **Delesi ($C_{\text{del}}$)**, dan **Insersi ($C_{\text{ins}}$)**:

#### 1. Matriks Substitusi ($C_{\text{sub}}$)
| Kategori Hubungan Fonetik & Pasangan Huruf | Level 1: Pemula (*Ibtida'i*) | Level 2: Menengah (*Mutawassith*) | Level 3: Mahir (*Tahsin*) |
| :--- | :---: | :---: | :---: |
| **Identik (Tamatsul)** (`ب` $\leftrightarrow$ `ب`) | `0.00` | `0.00` | `0.00` |
| **Beda Harakat (Vokal Pendek)** (`بَ` $\leftrightarrow$ `بِ` / `بُ`) | `0.15` *(Toleransi tinggi)* | `0.30` | **`0.50`** *(I'rab fatal)* |
| **Mutajanisain & Pasangan Tebal-Tipis (Tafkhim-Tarqiq)**<br>• Titik artikulasi sama / sangat berdekatan: `ت` $\leftrightarrow$ `ط`, `ث` $\leftrightarrow$ `ظ`, `د` $\leftrightarrow$ `ط`<br>• Pasangan tebal-tipis lidah gigi: `س` $\leftrightarrow$ `ص`, `ذ` $\leftrightarrow$ `ز` | **`0.10`** *(Tidak dimerahkan)* | **`0.35`** *(Status periksa kuning)* | **`0.70`** *(Penalti tegas merah)* |
| **Mutaqaribain (Satu Organ Besar, Bergeser Titik)**<br>• Pangkal lidah: `ق` $\leftrightarrow$ `ك`<br>• Ujung lidah samping: `ل` $\leftrightarrow$ `ر` $\leftrightarrow$ `ن`<br>• Lidah tengah vs bibir: `ج` $\leftrightarrow$ `ش` | **`0.25`** | **`0.60`** | **`0.85`** |
| **Kaidah Tajwid (Mad, Ghunnah, Tasydid)**<br>• Perubahan durasi / dengung tanpa merusak konsonan | `0.20` *(Fokus kelancaran konsonan)* | **`0.75`** *(Fokus evaluasi utama)* | **`0.85`** |
| **Mutaba'idain (Beda Organ Total / Lintas Organ)**<br>Contoh: `ح` $\leftrightarrow$ `م`, `ع` $\leftrightarrow$ `ب`, `ق` $\leftrightarrow$ `ف` | `1.00` *(Salah total)* | `1.00` | `1.00` |

#### 2. Matriks Delesi ($C_{\text{del}}$ — Huruf Referensi Hilang / Tidak Terbaca)
| Jenis Karakter yang Hilang | Level 1: Pemula | Level 2: Menengah | Level 3: Mahir | Penjelasan Tajwid |
| :--- | :---: | :---: | :---: | :--- |
| **Konsonan Inti Hijaiyah** (misal Lam pada *Al-Hamdu*) | `1.00` | `1.00` | `1.00` | *Lahn Jali* fatal (mengurangi huruf kitabullah). |
| **Mad Thabi'i / Vokal Panjang** (terbaca 1 harakat) | `0.20` | `0.50` | `0.80` | Pengurangan ketukan mad tanpa menghilangkan konsonan. |
| **Karakter Wasal / Idgham Syamsiyyah** | `0.00` | `0.00` | `0.00` | Tulisan ada namun bunyi hukumnya lebur (misal: *Wasy-Syamsi*). |

#### 3. Matriks Insersi ($C_{\text{ins}}$ — Bunyi Ekstra Terdeteksi)
| Jenis Bunyi Tambahan | Level 1: Pemula | Level 2: Menengah | Level 3: Mahir | Penjelasan Fonetik |
| :--- | :---: | :---: | :---: | :--- |
| **Desah Nafas / Noise Mikrofon HP** (`ه`, `ء`, hembusan) | `0.20` | `0.30` | `0.40` | Mereduksi *false penalty* akibat desah nafas dekat mic. |
| **Kelebihan Ketukan Mad / Vokal Memanjang** | `0.20` | `0.40` | `0.60` | Bunyi vokal ditahan melebihi batas harakat semestinya. |
| **Pengulangan Konsonan / Gagap** (*Al-Ham-Ham-du*) | `0.80` | `0.90` | `1.00` | Menambah suku kata / konsonan tidak sah. |

---

### C. Skema Ambang Batas Feedback Visual Mushaf (Thresholds)

Persentase kemiripan kata dihitung dengan rumus:
$$\text{Similarity} = \max\left(0, \left(1 - \frac{D_{\text{weighted}}}{N_{\text{target}}}\right)\right) \times 100\%$$

Status warna visual kata pada mushaf 15-baris ditentukan berdasarkan tabel ambang batas berikut:

| Status Visual & Makna Pedagogis | Level 1: Pemula (*Ibtida'i*) | Level 2: Menengah (*Mutawassith*) | Level 3: Mahir (*Tahsin*) |
| :--- | :---: | :---: | :---: |
| 🟢 **Hijau (`passed` / Fasih)** | $\text{Skor} \ge 70\%$ | $\text{Skor} \ge 80\%$ | $\text{Skor} \ge 90\%$ |
| 🟡 **Kuning (`tajweedWarn` / Periksa Tajwid)** | $50\% \le \text{Skor} < 70\%$ | $60\% \le \text{Skor} < 80\%$ | $75\% \le \text{Skor} < 90\%$ |
| 🔴 **Merah (`makhrajError` / Salah Makhraj)** | $\text{Skor} < 50\%$ | $\text{Skor} < 60\%$ | $\text{Skor} < 75\%$ |

---

### D. Parameter Akustik Durasi Tajwid (Threshold Detik / Milidetik)

Mengacu pada tempo tilawah standar pembelajaran (*At-Tadwir*), di mana $1\text{ Harakat} \approx 300\text{ ms}$ ($0.3\text{ detik}$), evaluasi durasi mad dan ghunnah diukur berbasis selisih timestamp frame keluaran Zipformer:

$$\Delta t = t_{\text{end}} - t_{\text{start}}$$

| Kaidah Tajwid | Standar Ketukan | Rentang Ideal (Detik) | Toleransi Level Pemula | Toleransi Level Menengah | Toleransi Level Mahir |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Mad Thabi'i (Asli)** | 2 Harakat | $0.55 - 0.75\text{ s}$ | $\ge 0.40\text{ s}$ (Lulus) | $0.50 - 0.85\text{ s}$ | $0.55 - 0.75\text{ s}$ (Ketat) |
| **Ghunnah Musyaddadah / Ikhfa** | 2 Harakat Penuh | $0.60 - 0.80\text{ s}$ | $\ge 0.35\text{ s}$ | $0.55 - 0.90\text{ s}$ | $0.60 - 0.80\text{ s}$ |
| **Mad Wajib / Jaiz (`ٓ`)** | 4 – 5 Harakat | $1.20 - 1.60\text{ s}$ | $\ge 0.80\text{ s}$ | $1.10 - 1.75\text{ s}$ | $1.20 - 1.60\text{ s}$ |
| **Mad Lazim (Kilmi/Harfi)** | 6 Harakat Penuh | $1.80 - 2.20\text{ s}$ | $\ge 1.30\text{ s}$ | $1.60 - 2.30\text{ s}$ | $1.80 - 2.20\text{ s}$ |

#### Komponen Deteksi & Evaluasi Durasi Akustik (Audio Frame Pipeline):
1. **Ekstraksi Timestamp dari Model Zipformer**:
   - Runtime Sherpa-ONNX menyediakan metadata frame waktu pada token keluaran:
     ```dart
     final tokenDurationMs = (token.endTime - token.startTime) * 1000;
     ```
2. **Kalkulasi Deviasi Durasi ($\text{Penalty}_{\text{duration}}$)**:
   - Jika durasi audio $\Delta t$ berada di bawah batas minimum rentang ideal ($t_{\text{min}}$):
     $$\text{Penalty}_{\text{duration}} = \min\left(1.0, \frac{t_{\text{min}} - \Delta t}{t_{\text{min}}}\right) \times C_{\text{tajweed}}$$
   - Penalti durasi ini kemudian diintegrasikan ke biaya operasi Delesi/Substitusi token mad pada baris Levenshtein DP.
3. **Penyajian Visual pada Word Detail Sheet (Feedback Komponen Detik)**:
   - Antarmuka koreksi menyajikan indikator visual durasi riil vs target ideal:
     * *Label*: "Durasi Mad Terdeteksi: **0.85 detik** (Target Mahir: **1.20 – 1.60 detik**)"
     * *Indikator Bar*: Visual meter warna (Kuning = Kurang ketukan, Hijau = Durasi pas, Merah = Terlalu pendek/hilang).

---

### E. Mekanisme Alur Belajar: Leveling Adaptif vs Koreksi Mahir (Scaffolding Pedagogy)

Terdapat pertanyaan metodologis krusial: *"Apakah siswa memilih level ini secara manual atau sistem mengoreksi terus ke standar Mahir?"*

Sistem Sobat Ngaji menerapkan pendekatan **Progressive Scaffolding (Talaqqi Bertingkat)** yang mencakup kedua fungsi tersebut:

1. **Fleksibilitas Siswa / Guru (Preset Mode)**:
   - Guru atau siswa dapat memilih mode awal (**Pemula**, **Menengah**, atau **Mahir**) saat latihan mandiri agar siswa tidak frustrasi di awal belajar.
2. **Koreksi Transparan Menuju Standar Mahir (Dual Feedback)**:
   - Evaluasi di level Pemula dan Menengah **tetap mencatat deviasi standar Mahir di latar belakang**.
   - Ketika siswa Pemula menyelesaikan bacaan, sistem meluluskan kata tersebut (Hijau), namun pada lembar rincian kata (*Word Detail Sheet*) tetap disajikan catatan progresif:
     > *"Bagus, bacaanmu sudah lancar! Catatan untuk naik ke level Mahir: Panjang Mad Wajib tahan hingga 1.5 detik lagi ya."*
3. **Auto-Progression (Naik Level Otomatis)**:
   - Jika siswa di level Pemula konsisten memperoleh skor $> 85\%$ pada 3 halaman berturut-turut, sistem merekomendasikan untuk naik ke level Menengah, dan seterusnya hingga level Mahir (Tahsin Murni).

---

## 7. Target Kontribusi Skripsi (Bab 4 & Sidang)

1. **Kontribusi Teoretis:**
   * Memformulasikan matriks penalti diskrit *Multi-Level Adaptive Weighted Levenshtein Distance* yang terverifikasi selaras dengan doktrin ilmu tajwid klasik *Al-Jazariyyah* dan kebutuhan pedagogis sekolah menengah.
2. **Kontribusi Praktis & Rekayasa:**
   * Membuktikan bahwa kombinasi model *Zipformer INT8* dan *Adaptive Weighted Levenshtein* dapat dieksekusi secara instan pada *edge device* (smartphone santri) dengan konsumsi RAM rendah ($< 150\text{ MB}$) dan latensi inferensi di bawah $200\text{ ms}$ per kata.
