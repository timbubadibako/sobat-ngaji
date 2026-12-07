# Modul Evaluasi Fonetik: Tajweed & Makhraj-Weighted Levenshtein Distance

Dokumen ini menjelaskan implementasi teknis, letak kode, formulasi matematis, dan pembobotan fonetis dalam sistem evaluasi bacaan Al-Qur'an pada **Sobat Ngaji**. Sistem ini **bukan** Levenshtein standar (vanilla cost = 1), melainkan algoritma modifikasi berbasis taksonomi makharijul huruf dan kaidah tajwid berbobot adaptif.

---

## 1. Letak File Kode Sumber

1. **Konfigurasi Bobot & Taksonomi Fonetik Al-Qur'an**:
   - Path: `lib/features/local_asr/domain/entities/weighted_levenshtein_config.dart`
   - Berisi entitas persona adaptif (`RecitationLevel`), matriks rumpun makhraj (`QuranPhoneticTaxonomy`), relasi fonetik (`PhoneticRelation`), dan parameter penalti operasi DP (`WeightedLevenshteinConfig`).
2. **Mesin Dynamic Programming (DP) & Alignment Kata**:
   - Path: `lib/features/local_asr/data/local_evaluation_service.dart`
   - Fungsi utama:
     - `_weightedAlign()`: Implementasi matriks DP 2D dengan penalti asimetris dan backtracking jalur optimal.
     - `_calculateSubCost()`: Perhitungan penalti substitusi berbasis klasifikasi makhraj.
     - `_calculateDelCost()` & `_calculateInsCost()`: Perhitungan penalti penghapusan/penyisipan (mad vs konsonan vs noise).
     - `alignPartial()`: Sinkronisasi realtime per kata ke rentang teks mushaf.

---

## 2. Mengapa Bukan Levenshtein Vanilla?

Pada Levenshtein konvensional:
$$Cost(\text{substitusi}) = 1, \quad Cost(\text{penghapusan}) = 1, \quad Cost(\text{penyisipan}) = 1$$

Kelemahan jika diterapkan pada tilawah Al-Qur'an:
1. **Mengabaikan Karakteristik Organ Bicara**: Kesalahan tertukarnya huruf satu makhraj seperti $ت$ (*Ta*) $\leftrightarrow$ $ط$ (*Tha*) disamakan hukumannya dengan tertukarnya huruf yang jauh organ seperti $ت$ (*Ta*) $\leftrightarrow$ $م$ (*Mim*).
2. **Mengabaikan Derajat Kesalahan Tajwid**: Santri pemula yang kurang panjang mad (2 harakat menjadi 1 harakat) dihukum sama beratnya dengan santri yang menghilangkan konsonan huruf hijaiyah pokok.
3. **Tidak Fleksibel Terhadap Persona**: Standar penilaian santri pemula (anak-anak) harus toleran terhadap desah nafas dan ketukan nada, sedangkan standar hafizh/mahir harus menuntut presisi makhraj tinggi.

---

## 3. Formulasi Matematis Dynamic Programming

Diberikan sekuens target referensi $R = (r_1, r_2, \dots, r_m)$ dan sekuens prediksi ASR hipotesis $H = (h_1, h_2, \dots, h_n)$. Matriks $D \in \mathbb{R}^{(m+1) \times (n+1)}$ dihitung dengan rekursi:

$$D(0, 0) = 0$$

$$D(i, 0) = D(i-1, 0) + C_{\text{del}}(r_i) \quad \forall i \in \{1, \dots, m\}$$

$$D(0, j) = D(0, j-1) + C_{\text{ins}}(h_j) \quad \forall j \in \{1, \dots, n\}$$

$$D(i, j) = \min \begin{cases}
D(i-1, j) + C_{\text{del}}(r_i) & \text{(Deletion)} \\
D(i, j-1) + C_{\text{ins}}(h_j) & \text{(Insertion)} \\
D(i-1, j-1) + C_{\text{sub}}(r_i, h_j) & \text{(Substitution)}
\end{cases}$$

Skor kemiripan dinormalisasi ke rentang persentase $[0, 100]\%$:
$$\text{Similarity} = \left( 1 - \frac{D(m, n)}{\max(m, 1)} \right) \times 100\%$$

---

## 4. Matriks Bobot Fonetis & Kaidah Makhraj

Relasi antara fonem target $r_i$ dan fonem deteksi $h_j$ diklasifikasikan oleh kelas `QuranPhoneticTaxonomy.classifyRelation(r, h)` ke dalam hierarki:

### A. Substitusi ($C_{\text{sub}}$)

| Relasi Fonetik | Definisi Ilmu Tajwid | Contoh Pasangan Fonem | Cost Pemula | Cost Menengah | Cost Mahir |
| :--- | :--- | :--- | :---: | :---: | :---: |
| **Identical** | Karakter persis sama | $ب \leftrightarrow ب$ | `0.00` | `0.00` | `0.00` |
| **Vowel Variation** | Variasi harakat pendek | $a \leftrightarrow i, \ u$ | `0.15` | `0.30` | `0.50` |
| **Mutajanisain** | Titik kontak makhraj sama, beda sifat/tebal-tipis | $\{ط, د, ت\}, \{ظ, ذ, ث\}, \{ص, ز, س\}, \{غ, خ\}, \{ع, ح\}, \{ء, ه\}, \{ب, م, و\}$ | `0.10` | `0.35` | `0.70` |
| **Mutaqaribain** | Organ sama, titik kontak berdekatan | $\{ق, ك\}, \{ل, ن, ر\}, \{ج, ش, ي\}, \{س, ش\}, \{ث, س\}, \{ذ, ز\}$ | `0.25` | `0.60` | `0.85` |
| **Tajweed Rule** | Aturan Mad (panjang) & Ghunnah (dengung) | $\{ا, و, ي, aa, uu, ii\}$ atau $\{ن, م, \text{tanwin}\}$ | `0.20` | `0.75` | `0.85` |
| **Mutaba'idain** | Beda organ total / artikulasi berjauhan | $ت \leftrightarrow م$, $ق \leftrightarrow ب$ | `1.00` | `1.00` | `1.00` |

### B. Penghapusan ($C_{\text{del}}$)
1. **Mad Terlewat** ($aa, ii, uu, ٰ$): Penalti `0.20` (pemula) s/d `0.80` (mahir).
2. **Harakat Terlewat**: Penalti sebanding `vowelSubCost` (`0.15` - `0.50`).
3. **Konsonan Inti Terlewat**: Penalti penuh `1.00` di semua level (karena menggugurkan huruf Al-Qur'an).

### C. Penyisipan ($C_{\text{ins}}$)
1. **Desah Nafas / Noise Ringan** ($ه, ء, \text{spasi}$): Penalti ringan `0.20` - `0.40`.
2. **Mad Berlebih (Over-elongation)**: Penalti `0.20` - `0.60`.
3. **Repetisi Konsonan Asing**: Penalti berat `0.80` - `1.00`.

---

## 5. Fitur Durational & Toleransi Hamzah Wasal

1. **Durational Levenshtein (Token Pengganda Mad)**:
   - Token mad dinormalisasi menjadi perpanjangan harakat kembar (`aa`, `ii`, `uu`, `ٰ`).
   - Jika bacaan hanya 1 harakat saat target membutuhkan 2 harakat (atau sebaliknya), alignment mendeteksi operasi delete/insert pada token vokal panjang dan memberikan penalti durasi tanpa menggagalkan konsonan huruf pokok.
2. **Hamzah Wasal Soft Match**:
   - Pada `local_evaluation_service.dart:145-156`, sistem memeriksa varian kata yang diawali Hamzah Wasal ($ءِ, ءَ, ءِ$).
   - Jika santri membaca dengan wasal (menyambung bacaan dari ayat/kata sebelumnya sehingga hamzah wasal tidak dilafalkan), modul otomatis menguji kesamaan dengan varian tanpa hamzah wasal dan mengambil skor tertinggi secara adil.
3. **Toleransi Noise Awal (Auto-Trim Stutter)**:
   - `_selectRepeatAware()` melakukan deteksi pengulangan kata pertama akibat jeda nafas atau keraguan santri sebelum memulai bacaan utama.

---

## 6. Output & Pemanfaatan di UI

Hasil perataan Weighted Levenshtein mengalir langsung ke widget interaktif:
1. Skor $\ge 80\%$ $\rightarrow$ `QuranWordStatus.approved` (Warna hijau).
2. Skor $60\% - 79\%$ $\rightarrow$ `QuranWordStatus.tajweedWarn` (Warna kuning / perlu dicek).
3. Skor $< 60\%$ $\rightarrow$ `QuranWordStatus.makhrajError` (Warna merah / perlu diulang).

Santri dapat mengetuk kata pada `AyahHighlightCard` untuk membuka `WordDetailSheet`, yang menampilkan komparasi fonem rujukan vs fonem terdeteksi serta catatan koreksi tajwid spesifik.
