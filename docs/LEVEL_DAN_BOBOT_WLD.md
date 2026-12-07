# Spesifikasi 3 Level Evaluasi & Pembobotan Weighted Levenshtein Distance (WLD)

Dokumen ini merupakan rujukan formal bab metodologi (Bab 3) dan landasan teori (Bab 2) skripsi mengenai konfigurasi nilai numerik riil algoritma *Weighted Levenshtein Distance* pada aplikasi Sobat Ngaji.

---

## 1. Tiga Level Klasifikasi Relasi Fonetis Makhraj (Level Internal Algoritma)

Sesuai kaidah ilmu tajwid klasik (*Hidayat al-Mustafid* / *Matn Jazariyyah*), interaksi artikulasi antardua huruf hijaiyah saat terjadi substitusi fonem dikelompokkan ke dalam **3 Level Relasi Fonetis**:

Rujukan kode: `lib/features/local_asr/domain/entities/weighted_levenshtein_config.dart`

| Level Relasi | Kategori Tajwid | Definisi Fonetik | Nilai Bobot Penalti ($C$) | Pasangan Fonem dalam Kode | Dampak pada Skor Kemiripan ($S$) |
| :---: | :--- | :--- | :---: | :--- | :--- |
| **Level 1** | **Mutaqaribain** (Makhraj Berdekatan) | Titik artikulasi berdekatan dengan sifat huruf berbeda tipis | **0.40** (`closeMakhrajCost`) | `th` $\leftrightarrow$ `s`, `dh` $\leftrightarrow$ `z`, `kh` $\leftrightarrow$ `gh` | Penalti ringan; mengakomodasi transisi artikulasi siswa pemula |
| **Level 2** | **Mutajanisain** (Sebagian Sifat Sejenis) | Satu titik artikulasi (*makhraj*) sama namun berbeda sifat (*jahr/hams*, *isti'la/istifal*) | **0.60** (`similarMakhrajCost`) | `t` $\leftrightarrow$ `d`, `t` $\leftrightarrow$ `th`, `d` $\leftrightarrow$ `dh` | Penalti menengah; penekanan artikulasi huruf belum sempurna |
| **Level 3** | **Mutaba'idain** (Makhraj Berjauhan) | Titik artikulasi dan sifat huruf saling berjauhan (*lahn jali* fatal) | **1.50** (`farMakhrajCost`) | `h` $\leftrightarrow$ `k`, `3` (`'ain`) $\leftrightarrow$ `2` (`hamzah`), `q` $\leftrightarrow$ `k` | Penalti berat; menjatuhkan skor secara drastis karena mengubah esensi makna |

---

## 2. Parameter Operasi Tambahan (Vokal & Durasi Mad)

Selain 3 level relasi konsonan di atas, matriks DP WLD mengakomodasi variasi vokal pendek dan panjang harakat mad:

| Simbol Parameter | Nama Parameter Kode | Nilai Bobot | Justifikasi Linguistik & Fonetis |
| :--- | :--- | :---: | :--- |
| $C_{\text{vowel}}$ | `vowelSubCost` | **0.30** | Variasi dialek vokal pendek ($a \leftrightarrow i \leftrightarrow u$) tanpa mengubah kerangka konsonan kata |
| $\text{Cost}_{\text{del-mad}}$ | `madDelCost` | **1.20** | Mengabaikan ketukan panjang mad 2 harakat (delesi token ekspansi `aa`, `ii`, `uu`) |
| $\text{Cost}_{\text{sub-mad}}$ | `madSubCost` | **1.50** | Kesalahan substitusi ketukan mad |
| $\text{Cost}_{\text{ins-noise}}$ | `noiseInsCost` | **0.15** | Penalti ringan atas insersi desah nafas / artefak CTC decoder |
| $\text{Cost}_{\text{del-std}}$ | `defaultDelCost` | **1.00** | Delesi konsonan standar |
| $\text{Cost}_{\text{ins-std}}$ | `defaultInsCost` | **1.00** | Insersi konsonan standar |

---

## 3. Tiga Level Status Kelulusan & Umpan Balik (Level Output Siswa)

Nilai kemiripan akhir ($S$) dihitung melalui formula normalisasi jarak edit berbobot:

$$S = \max\left(0, \ 1 - \frac{D(M, N)}{\max(L_{\text{ref}}, L_{\text{hyp}})}\right) \times 100\%$$

Nilai $S$ dipetakan ke dalam **3 Level Kategori Evaluasi Pengguna**:

Rujukan kode: `lib/features/local_asr/domain/entities/tajweed_evaluation_result.dart`

| Tingkat Evaluasi | Predikat Tajwid | Rentang Skor Kemiripan ($S$) | Representasi Warna UI | Logika Aksi Aplikasi |
| :---: | :--- | :---: | :---: | :--- |
| **Tingkat 1** | **Mumtaz (Sangat Baik / Tartil)** | $S \ge 85.0\%$ | **Hijau** (`#2E7D32`) | Bacaan dinyatakan lulus sempurna; sistem otomatis membuka navigasi ke ayat berikutnya |
| **Tingkat 2** | **Jayyid (Cukup / Lulus Bersyarat)** | $70.0\% \le S < 85.0\%$ | **Kuning / Amber** (`#F57F17`) | Bacaan lulus ambang batas dasar, namun menampilkan teks sorot kuning untuk huruf yang perlu diperbaiki |
| **Tingkat 3** | **Dha'if (Perlu Latihan / Remedial)** | $S < 70.0\%$ | **Merah** (`#C62828`) | Bacaan tidak lulus; memicu rekomendasi visual artikulasi makhraj dan mewajibkan rekaman ulang |

*Catatan Implementasi Biner: Ambang batas kelulusan tunggal (*pass threshold*) pada sistem dikunci pada $S \ge 80.0\%$ (`passThreshold = 0.80`), di mana nilai di bawah $80.0\%$ mengategorikan percobaan santri sebagai `needsPractice = true`.*
