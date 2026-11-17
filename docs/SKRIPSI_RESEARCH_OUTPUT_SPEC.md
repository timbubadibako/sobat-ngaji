# Spesifikasi Output Riset Skripsi & Instrumen Pengujian Lapangan

**Judul Tugas Akhir**:  
*Penerapan Algoritma Sequence Alignment untuk Deteksi Pelafalan Makhraj dan Kaidah Tajwid Berbasis Mobile Studi Kasus MAN 1 Kuningan*

**Program Studi**: S1 Teknik Informatika, Fakultas Ilmu Komputer, Universitas Kuningan (FKOM UNIKU)  
**Pedoman Acuan**: Buku Pedoman Skripsi FKOM UNIKU Tahun 2025  
**Klaster Keilmuan**: Artificial Intelligence (#7) & Mobile-based Applications (#14)

---

## 1. Pemetaan Output Riset ke Struktur Naskah Skripsi

```
┌────────────────────────────────────────────────────────────────────────┐
│                        STRUKTUR OUTPUT SKRIPSI                         │
├────────────────────────────────────────────────────────────────────────┤
│ Bab 3 (Metodologi) : Matriks Uji, Ground Truth, Skenario MAN 1 Kng     │
│ Bab 4 (Hasil/Uji)  : Confusion Matrix, CER/PER, Latensi, UAT/SUS       │
│ Bab 5 (Kesimpulan) : Menjawab Rumusan Masalah (Akurasi & Kelayakan)    │
│ Lampiran Naskah    : Rekapitulasi CSV Uji 30 Siswa + Validasi Guru PAI │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Populasi, Sampel, & Skenario Studi Kasus MAN 1 Kuningan

### A. Subjek Penelitian
1. **Responden Siswa**: 30 Siswa MAN 1 Kuningan (Kelas X & XI Peminatan Keagamaan / Reguler).
   - Kategori Kemampuan: 10 Tingkat Dasar (*Mubtadi'*), 10 Tingkat Menengah (*Mutawassith*), 10 Tingkat Mahir (*Mahir*).
2. **Pakar Penilai (Ground Truth / Gold Standard)**:
   - 2 Guru Tahsin / Pembina Keagamaan MAN 1 Kuningan bertindak sebagai *human annotator* independen untuk memberi label benar/salah pada rekaman bacaan siswa.

### B. Dataset Ayat Uji (Testbed Corpus)
Dipilih 10 ayat representatif yang memuat seluruh hukum tajwid kritis dan titik rawan kesalahan makhraj:

| No | Ayat Uji | Fokus Makhraj Kritis | Fokus Kaidah Tajwid |
|:---|:---|:---|:---|
| 1 | QS. Al-Fatihah: 2 | `ح` (Wasathul Halq) vs `هـ` | Mad Thabi'i |
| 2 | QS. Al-Fatihah: 7 | `ض` (Hafatul Lisan) vs `د`, `غ` vs `ق` | Ghairil Maghdhubi (Idzhar Qamariyah) |
| 3 | QS. Al-Falaq: 1-3 | `ق` (Aqshal Lisan) | Qalqalah Kubra (di akhir ayat) |
| 4 | QS. Al-Ikhlas: 1-4 | `د` (Qalqalah), `ك` vs `ق` | Qalqalah Sughra & Kubra, Idzhar |
| 5 | QS. An-Nas: 1-6 | `س` vs `ش`, `نّ` | Ghunnah Musyaddadah |
| 6 | QS. Al-Kafirun: 1-6 | `ع` (Wasathul Halq) vs `ء` | Mad Jaiz Munfashil |
| 7 | QS. Al-Ma'un: 1-3 | `ي` vs `ع` | Idgham Bighunnah |
| 8 | QS. Al-Qari'ah: 1-5 | `ع`, `ط` (Ithbaq) | Qalqalah, Mad Wajib Muttashil |
| 9 | QS. Al-Humazah: 1 | `هـ` vs `ح` | Idgham Bilaghunnah (`وَيْلٌ لِّكُلِّ`) |
| 10 | QS. Al-Baqarah: 17-18 | `ص`, `مّۢ` (Iqlab) | Iqlab (`صُمٌّۢ بُكْمٌ`), Ikhfa Haqiqi |

---

## 3. Matriks Pengujian Bab 4 (Hasil dan Pembahasan)

### A. Pengujian Akurasi Deteksi Algoritma Sequence Alignment

Evaluasi dilakukan menggunakan **Confusion Matrix** biner terhadap vonis sistem dibandingkan penilaian guru pakar:

$$\text{Accuracy} = \frac{TP + TN}{TP + TN + FP + FN} \times 100\%$$

$$\text{Precision} = \frac{TP}{TP + FP} \times 100\%$$

$$\text{Recall} = \frac{TP}{TP + FN} \times 100\%$$

$$\text{F1-Score} = 2 \times \frac{\text{Precision} \times \text{Recall}}{\text{Precision} + \text{Recall}}$$

#### 1. Tabel Deteksi Kesalahan Makhraj Huruf (Target Bab 4):
| Kategori Makhraj | TP | FP | TN | FN | Presisi (%) | Recall (%) | Akurasi (%) | F1-Score |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Al-Halq (`ء هـ ع ح غ خ`) | - | - | - | - | - | - | - | - |
| Al-Lisan (`ق ك ض ص ط ...`) | - | - | - | - | - | - | - | - |
| Asy-Syafatain (`ف ب م و`) | - | - | - | - | - | - | - | - |
| **Rata-Rata Total** | - | - | - | - | $\ge 85\%$ | $\ge 85\%$ | $\ge 85\%$ | $\ge 0.85$ |

#### 2. Tabel Deteksi Kaidah Tajwid (Target Bab 4):
| Kaidah Tajwid | Pengujian Siswa ($N$) | Deteksi Benar | Deteksi Salah | Akurasi (%) |
|:---|:---:|:---:|:---:|:---:|
| Ghunnah Musyaddadah | 60 sampel | - | - | - |
| Qalqalah (Sughra / Kubra) | 60 sampel | - | - | - |
| Ikhfa Haqiqi | 60 sampel | - | - | - |
| Idgham (Bighunnah / Bilaghunnah)| 60 sampel | - | - | - |
| Iqlab | 30 sampel | - | - | - |
| Mad Thabi'i | 60 sampel | - | - | - |

---

### B. Pengujian Metrik Akustik ASR & Levenshtein DP

| Parameter Akustik | Rumus Perhitungan | Standar Skripsi / Target |
|:---|:---|:---|
| **Character Error Rate (CER)** | $\frac{S + D + I}{N_{char}} \times 100\%$ | $\le 12.0\%$ pada pelafalan fasih |
| **Phoneme Error Rate (PER)** | $\frac{S_p + D_p + I_p}{N_{phoneme}} \times 100\%$ | $\le 15.0\%$ |
| **Word Error Rate (WER)** | $\frac{S_w + D_w + I_w}{N_{word}} \times 100\%$ | $\le 8.0\%$ |
| **Levenshtein Edit Distance** | $\min(S, D, I)$ pada matriks DP | Ditampilkan di UI Telemetri |

---

### C. Pengujian Kinerja Komputasi On-Device (Mobile Hardware Testbed)

Pengujian dilakukan pada perangkat uji fisik Android (Spesifikasi standar siswa MAN 1 Kuningan, misal MediaTek Helio G85 / Snapdragon 680, RAM 4GB):

| Parameter Teknis | Metrik / Satuan | Target Kinerja |
|:---|:---|:---|
| **Inference Latency ASR** | Milidetik (ms) per kata | $\le 180\text{ ms}$ |
| **Execution Time DP Alignment** | Milidetik (ms) per ayat | $\le 30\text{ ms}$ |
| **Real-Time Factor (RTF)** | $\text{Waktu Proses} / \text{Durasi Audio}$ | $\text{RTF} \le 0.45$ (Real-time murni) |
| **Konsumsi Memori RAM** | Megabyte (MB) saat inferensi aktif | $\le 140\text{ MB}$ |
| **Ukuran Model ONNX INT8** | Megabyte (MB) di storage lokal | $\le 45\text{ MB}$ (Offline total) |

---

### D. Pengujian Kesesuaian Pakar (Inter-Rater Agreement)

Mengukur derajat kesepakatan antara keputusan sistem Sobat Ngaji dengan 2 guru tahsin MAN 1 Kuningan menggunakan koefisien **Cohen's Kappa ($\kappa$)**:

$$\kappa = \frac{P_o - P_e}{1 - P_e}$$

- $P_o$ : Proporsi kesepakatan observasi aktual.
- $P_e$ : Proporsi kesepakatan peluang hipotetis.
- **Kriteria Keberhasilan**: Nilai $\kappa \ge 0.75$ (*Substantial Agreement* menuju *Almost Perfect*).

---

### E. Pengujian Penerimaan Pengguna (UAT / System Usability Scale)

Kuesioner standar SUS (10 pertanyaan skala Likert 1-5) disebarkan kepada 30 siswa dan guru MAN 1 Kuningan:
- **Target Skor Rata-Rata SUS**: $\ge 72.5$ (Kategori: **Grade B / Good / Acceptable**).

---

## 4. Fitur Aplikasi: Ekspor Data Riset (CSV/JSON) untuk Sidang

Aplikasi wajib memiliki antarmuka tersembunyi/khusus peneliti (*Research Export Mode*) yang dapat diakses di menu Profil / Pengaturan:
- **Format Berkas**: `eksperimen_man1_kuningan_[timestamp].csv`
- **Struktur Kolom Data**:
  1. `session_id`
  2. `student_id` (Anonim: S01 s/d S30)
  3. `student_tier` (Mubtadi / Mutawassith / Mahir)
  4. `surah_number`
  5. `ayah_number`
  6. `target_text`
  7. `asr_transcript`
  8. `dp_alignment_path`
  9. `levenshtein_distance`
  10. `cer`
  11. `per`
  12. `detected_errors` (JSON array: huruf/tajwid & jenis eror)
  13. `system_verdict` (Passed / Makhraj Error / Tajwid Warn)
  14. `expert_ground_truth` (Passed / Error)
  15. `latency_ms`
  16. `rtf`
  17. `timestamp`

Data CSV ini langsung diimpor ke Excel/SPSS/Python untuk membuat tabel dan grafik di naskah Bab 4 skripsi.
