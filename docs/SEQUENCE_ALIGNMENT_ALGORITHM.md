# Spesifikasi Algoritma Sequence Alignment & Dynamic Programming (DP)

Dokumen ini adalah cetak biru matematis, algoritmik, dan pemetaan penentuan status benar/salah (*green/yellow/red/pending*) pada sistem evaluasi pelafalan Al-Qur'an Sobat Ngaji, baik pada level ayat tunggal maupun kontinuitas halaman penuh 15-baris.

---

## 1. Fondasi Teori & Arsitektur Algoritma

Evaluasi pelafalan Al-Qur'an pada teks Arab/Rasm Utsmani menghadapi tantangan non-trivial:
1. **Model ASR menghasilkan output kontinu (tanpa spasi yang andal)**.
2. **Kaidah Wasal**: Akhir kata pertama bersambung fonetiknya dengan awal kata kedua (misal: *bismi* + *allahi* diucapkan *bismillahi*).
3. **Elisi Fonetik**: Huruf tertulis seperti Hamzah Wasla (`ٱ`) tidak dibaca saat wasal.
4. **Self-Correction**: Pengguna mengulang suku kata di tengah bacaan (*false start* / pengulangan).

Sistem menggunakan **Hierarchical Alignment Architecture** dua tingkat:
```
Audio Stream (PCM 16kHz)
         │
         ▼
[Zipformer ASR Engine] ──> Output Hipotesis: "bismi lillaahi rrahmaani"
         │
         ▼
[Tingkat 1: Dynamic Programming Word Partition] ──> _splitPredictionByWords()
Memecah string ASR kontinu menjadi potongan per-kata target
         │
         ▼
[Tingkat 2: Wagner-Fischer Levenshtein DP Matrix] ──> _align()
Menghitung matriks jarak edit minimum (Substitusi, Delesi, Insersi)
         │
         ▼
[Tingkat 3: Phonetic & Tajweed Interpreter] ──> _interpret()
Mengklasifikasikan kesalahan: Makhraj, Harakat, Mad, Ghunnah
         │
         ▼
[Output Segmentasi Status]: PASSED (Hijau) | TAJWEED_WARN (Kuning) | MAKHRAJ_ERROR (Merah) | PENDING (Kursor Kunci)
```

---

## 2. Tingkat 1: Partisi Prediksi Kata Berbasis DP (`_splitPredictionByWords`)

Saat pengguna melafalkan beberapa kata, output ASR $P$ adalah satu string tunggal tanpa pemisah kata yang pasti. Algoritma harus membagi $P$ ke dalam $N$ kata target $T = [T_1, T_2, \dots, T_N]$.

### Rumusan Masalah Optimasi
Diberikan:
* Daftar target kata $T_1, T_2, \dots, T_N$
* String prediksi $P$ dengan panjang $|P|$

Tentukan indeks pemotong $0 = k_0 \le k_1 \le k_2 \le \dots \le k_N = |P|$ yang meminimalkan total biaya jarak edit:

$$\min \sum_{i=1}^{N} \text{Cost}(T_i, P[k_{i-1} : k_i])$$

Di mana:
$$\text{Cost}(T_i, S) = \begin{cases} 
\text{Levenshtein}(T_i, S) & \text{jika } S \neq \epsilon \\
|T_i| & \text{jika } S = \epsilon \text{ (kata belum terucap / pending)}
\end{cases}$$

### Implementasi Memoized Recursion:
```dart
_WordSplit solve(int wordIndex, int predictionIndex) {
  // Base case: seluruh target kata terpetakan
  if (wordIndex == targetWords.length) {
    return _WordSplit((prediction.length - predictionIndex).toDouble(), const []);
  }
  // Base case: audio/prediksi habis sebelum target kata selesai
  if (predictionIndex >= prediction.length) {
    final remaining = targetWords.length - wordIndex;
    return _WordSplit(0.0, List.filled(remaining, '')); // Sisa kata ditandai empty string (pending)
  }

  // Window pencarian panjang segmen kata:
  final minimumLength = (target.length - 4).clamp(0, target.length);
  final maximumLength = target.length + 8;

  // Jelajahi kemungkinan panjang segmen
  for (var len = minimumLength; len <= maximumLength; len++) {
    // Evaluasi jarak edit cabang ini + rekursi sisa kata
  }
  
  // Opsi fallback: anggap kata ini dilewati / kosong
}
```

---

## 3. Tingkat 2: Matriks Wagner-Fischer Levenshtein DP (`_align`)

Untuk membandingkan satu kata target $R$ (Reference) dan segmen hipotesis $H$ (Hypothesis):
Dibuat matriks $D$ berukuran $(|R|+1) \times (|H|+1)$:

$$D[i, j] = \begin{cases}
i & \text{jika } j = 0 \\
j & \text{jika } i = 0 \\
\min \begin{cases}
D[i-1, j] + 1 & \text{(Delesi fonem target)} \\
D[i, j-1] + 1 & \text{(Insersi fonem liar)} \\
D[i-1, j-1] + \text{Cost}(R[i], H[j]) & \text{(Kesesuaian / Substitusi)}
\end{cases} & \text{untuk } i, j > 0
\end{cases}$$

Di mana biaya substitusi $\text{Cost}(a, b) = 0$ jika $a = b$, dan $1$ jika $a \neq b$.

### Traceback Path (Rekonstruksi Operasi)
Dari sel $D[|R|, |H|]$, dilakukan penelusuran balik (*traceback*) ke $D[0, 0]$ untuk mengidentifikasi daftar operasi atomik:
* `equal`: Karakter sama persis.
* `replace`: Karakter target digantikan bunyi lain (potensi kesalahan **makhraj** atau **harakat**).
* `delete`: Karakter target tidak terbaca (potensi **mad dipendekkan** atau fonem hilang).
* `insert`: Ada bunyi tambahan (potensi **mad dipanjangkan berlebih** atau vokal liar).

---

## 4. Matriks Keputusan Klasifikasi Status (Hijau, Kuning, Merah, Pending)

Skor kesamaan (*similarity percentage*) dihitung dari Character Error Rate (CER):

$$\text{CER} = \frac{D[|R|, |H|]}{|R|}, \quad \text{Similarity} = \max\left(0, (1 - \text{CER}) \times 100\right)$$

### Tabel Matriks Aturan Evaluasi (`alignPartial`):

| Similarity | Kondisi Khusus | Status Segment | Visual UI | Arti Talaqqi & Respons Kursor |
|---|---|---|---|---|
| **Any** | String input adalah prefix tepat target kata (`startsWith`) | `correct` | **Hijau** (`passed`) | **Lolos Sempurna**. Kursor maju ke kata berikutnya. |
| $\ge \mathbf{85\%}$ | Artikulasi huruf & harakat cocok | `correct` | **Hijau** (`passed`) | **Lolos**. Minor acoustic noise diabaikan. Kursor maju. |
| $\mathbf{60\% - 84\%}$ | Ada deviasi harakat / mad / ghunnah | `uncertain` | **Kuning** (`tajweedWarn`) | **Peringatan Tajwid**. Kursor maju, kata dicatat untuk latihan ulang. |
| $\mathbf{35\% - 59\%}$ | Substitusi huruf konsonan (makhraj salah) | `incorrect` | **Merah** (`makhrajError`) | **Kesalahan Makhraj**. Kursor maju, huruf lemah dicatat ke radar Insight. |
| $<\mathbf{35\%}$ | Sesi masih berjalan (`finalResult == false`) | `pending` | **Normal / Kursor Biru** | **Noise / Suara Ngasal**. Kursor **TERKUNCI** (tidak boleh maju), kata tidak dinilai. |
| $<\mathbf{35\%}$ | Sesi selesai / tombol Stop ditekan (`finalResult == true`) | `incorrect` | **Merah** (`makhrajError`) | **Kata Gagal**. Pengguna melewati atau salah fatal membaca kata tersebut. |
| **0%** | Segmen string kosong ($S = \epsilon$) | `pending` | **Teks Polos** | **Belum Dibaca**. Menunggu giliran pembacaan pengguna. |

---

## 5. Pemetaan Fonetik Tajwid (`_interpret`)

Setiap operasi `replace`, `delete`, dan `insert` dipetakan ke hukum ilmu tajwid:

### 1. Kategori Makhraj (Substitusi Konsonan)
Jika terjadi substitusi antara dua huruf hijaiyah murni ($T \in \text{Letters}$ dan $H \in \text{Letters}$):
* Contoh: Target `س` (Sin), Terdeteksi `ش` (Syin) $\rightarrow$ Note: *"Perhatikan makhraj huruf س. Bunyi terdeteksi seperti ش."*
* Contoh: Target `ح` (Ha), Terdeteksi `خ` (Kha) $\rightarrow$ Note: *"Perhatikan makhraj huruf ح. Bersihkan artikulasi dari getaran tenggorokan atas (خ)."*

### 2. Kategori Harakat (Substitusi Vokal Pendek)
Jika terjadi substitusi antar tanda vokal:
* Contoh: Fathah (`َ`) terdeteksi Kasrah (`ِ`) $\rightarrow$ Note: *"Harakat fathah terdeteksi seperti kasrah."*

### 3. Kategori Mad (Delesi / Insersi Huruf Mad `ا`, `و`, `ي`)
* Jika huruf mad di-`delete`: Bunyi panjang dibaca pendek (misal: *kaafiruun* dibaca *kafirun*).
* Jika huruf mad di-`insert`: Bunyi pendek dipanjangkan berlebihan.

### 4. Kategori Ghunnah & Iqlab
* Deteksi pada huruf `ن`, `م`, tanda Tanwin `ً ٍ ٌ`, dan Mim Iqlab `ۢ`.

---

## 6. Daftar Potensi Eror & Strategi Mitigasi

Berikut adalah inventaris risiko kegagalan algoritma sequence alignment dan penanganannya:

### Potensi Eror 1: Alignment Collapse pada Audio Wasal
* **Pemicu**: Kata pertama berakhir vokal dan kata kedua berawalan vokal/Hamzah Wasla (misal: `بِسْمِ ٱللَّهِ`). Pengguna melafalkan *"bismillahi"* tanpa jeda.
* **Risiko**: DP memotong kata pertama menjadi *"bism"* dan kata kedua *"illahi"*, sehingga kata pertama dianggap salah harakat kasrahnya.
* **Mitigasi**: Kamus fonem (`LocalPhonemeMap`) memetakan target fonem kata kedua dengan mempertimbangkan hukum wasal (misal: `lillaahi` alih-alih `al-laahi`), dan toleransi DP diperlebar hingga $+8$ karakter ke depan.

### Potensi Eror 2: False Positive Suara Desah / Hening / "Aaaaa"
* **Pemicu**: Pengguna bernapas keras ke mikrofon, suara kipas angin, atau mengucap gumaman *"aaaaa"*.
* **Risiko**: String *"a"* mencocokkan huruf Alif/Fathah pada kata pertama, memajukan kursor secara salah (*ghost cursor progression*).
* **Mitigasi**: Penerapan threshold mutlak **$<35\%$ similarity $\rightarrow$ `pending`**. Input ngasal otomatis ditahan dan kursor tidak akan berpindah ke kata kedua jika kata pertama belum memenuhi kriteria valid.

### Potensi Eror 3: Deadlock pada Kata yang Terlewat (Skipped Words)
* **Pemicu**: Pengguna tidak sengaja melompati 1 kata (misal: langsung membaca kata ke-3).
* **Risiko**: Jika sliding window hanya menunggu kata ke-2, sistem akan freeze selamanya karena kata ke-2 tidak pernah diucapkan.
* **Mitigasi**: **Lookahead Window Horizon**. Jika kata ke-3 dan ke-4 cocok dengan tingkat keyakinan tinggi ($\ge 85\%$) sementara kata ke-2 tetap kosong, algoritma otomatis menandai kata ke-2 sebagai `makhrajError` / `unrecited` dan melompati kursor ke kata ke-3.

### Potensi Eror 4: Self-Correction Loop (Pengulangan Kata oleh Pengguna)
* **Pemicu**: Pengguna salah baca di awal, lalu sadar dan mengulang kembali kata tersebut: *"al-xamdu... al-hamdu lillahi"*.
* **Risiko**: String prediksi mengandung duplikasi kata. DP standar akan mengawinkan bacaan pertama yang salah dan mengabaikan bacaan kedua yang benar.
* **Mitigasi**: Modul `_selectRepeatAware` dan `_preferLaterRetrySegments` mendeteksi pola perbaikan diri (*inline superseded*), membuang potongan salah pertama, dan mengadopsi pelafalan terakhir yang paling sesuai dengan target.

### Potensi Eror 5: Ledakan Komputasi DP pada Input Panjang (Complexity Explosion)
* **Pemicu**: Menganalisis 1 halaman penuh (150 kata sekaligus) dalam 1 kali matriks Levenshtein.
* **Risiko**: Kompleksitas $O(N \times M)$ memakan waktu $> 3.000$ ms, menyebabkan UI Flutter freeze (jank 60fps drop).
* **Mitigasi**: **Fixed Sliding Window ($w = 8$ kata)**. Evaluasi hanya dijalankan pada 8 kata aktif di sekitar kursor. Kompleksitas dipangkas dari $O(150 \times 150)$ menjadi $O(8 \times 8)$ yang selesai dalam $< 5$ milidetik di background isolate.

---

## 7. Formula Metrik Evaluasi Akademik (Skripsi)

Untuk keperluan pengujian empiris dan publikasi ilmiah, metrik berikut dihitung pada akhir sesi tilawah:

1. **Phoneme Error Rate (PER)**:
   $$\text{PER} = \frac{S_p + D_p + I_p}{N_p}$$
   *Di mana $S_p$ = substitusi fonem, $D_p$ = delesi fonem, $I_p$ = insersi fonem, $N_p$ = total fonem referensi.*

2. **Character Error Rate (CER)**:
   $$\text{CER} = \frac{S_c + D_c + I_c}{N_c}$$

3. **Word Error Rate (WER)**:
   $$\text{WER} = \frac{\text{Jumlah Kata Salah (Kuning + Merah)}}{\text{Total Kata Terbaca}}$$

4. **Composite Score (0–100)**:
   $$\text{Score} = \text{round}\left(100 - (\text{CER} \times 40 + \text{PER} \times 40 + \text{WER} \times 20)\right)$$
   Dibatasi pada rentang $[0, 100]$.
