# INSTRUMEN PENILAIAN TILAWAH AL-QUR'AN (GROUND TRUTH EXPERT ANNOTATION)
**Proyek Riset Tugas Akhir:** Penerapan Algoritma *Weighted Levenshtein Distance* dengan On-Device *Zipformer* untuk Evaluasi Makhraj dan Tajwid  
**Lokasi Studi Kasus:** Sekolah Menengah Atas (MAN 1 Kuningan)  
**Ruang Lingkup Korpus Uji:** Al-Qur'an Juz 30 (Juz 'Amma)  

---

## 1. Identitas Penilai Ahli (Expert Annotator / Ustadz)
* **Nama Ustadz / Penguji:** ________________________________________
* **Latar Belakang / Sertifikasi Sanad / Lembaga:** ________________________________________
* **Tanggal Pengambilan Data:** ________________________________________

---

## 2. Petunjuk Pengisian untuk Ustadz / Penilai
1. Dengarkan rekaman suara tilawah siswa per-ayat/per-kata secara seksama melalui headphone.
2. Bandingkan pelafalan siswa dengan teks standar Mushaf Al-Qur'an Rasm Utsmani Kemenag RI.
3. Berikan penilaian pada setiap kata dengan salah satu dari 3 kode status mutu:
   * **[ V ] LULUS / FASIH (`passed`)**: Makhraj huruf tepat, harakat benar, kaidah tajwid terpenuhi.
   * **[ ! ] CATATAN TAJWID (`tajweedWarn`)**: Huruf konsonan benar, namun terdapat kekurangan pada durasi mad, dengung ghunnah, ketukan tasydid, atau makhraj tipis sejenis (*mutajanisain*).
   * **[ X ] SALAH MAKHRAJ / HURUF (`makhrajError`)**: Huruf tertukar dengan huruf lain (*lahn jali*), huruf hilang/tertinggal, atau salah harakat fatal yang mengubah makna.
4. Catat detail fonetik kesalahan pada kolom **Catatan Khusus Ustadz** (misal: *Huruf 'Ain terbaca Hamzah*, *Mad Thabi'i terbaca 1 harakat*, *Tasydid terlepas*).

---

## 3. Lembar Penilaian Ground Truth (Tabel Uji Sampel Surah)

### A. Data Siswa
* **Kode Responden:** `SISWA-______` (Contoh: `SISWA-P01` Pemula, `SISWA-M01` Menengah, `SISWA-T01` Mahir)
* **Kategori Tingkat Kemahiran Awal:** [ ] Pemula (*Ibtida'i*)  |  [ ] Menengah (*Mutawassith*)  |  [ ] Mahir (*Tahsin/Tahfiz*)
* **Surah yang Diuji:** ________________________________________ (Juz 30)

---

### B. Matriks Penilaian Per-Kata

| No. Ayat | Potongan Lafaz / Kata Referensi | Status Penilaian Ustadz `[ V / ! / X ]` | Jenis Kesalahan (Makhraj / Tajwid / Harakat) | Catatan Fonetik Khusus Ustadz |
| :---: | :--- | :---: | :--- | :--- |
| **Contoh** | بِسْمِ | **V** | - | Pelafalan kasrah dan sin hams sempurna. |
| **Contoh** | ٱللَّهِ | **!** | Tajwid (Lafdzul Jalalah) | Lam jalalah dibaca tipis (tarqiq), seharusnya tebal (tafkhim). |
| **Contoh** | ٱلرَّحْمَٰنِ | **X** | Makhraj (Al-Halq) | Huruf Ha (ح) terbaca Ha besar (ه). |
| **Contoh** | ٱلرَّحِيمِ | **V** | - | Pelafalan fasih, mad 'aridh lissukun tepat. |
| 1 | | | | |
| 1 | | | | |
| 1 | | | | |
| 2 | | | | |
| 2 | | | | |
| 2 | | | | |
| 3 | | | | |
| 3 | | | | |
| 3 | | | | |
| 4 | | | | |
| 4 | | | | |
| 5 | | | | |
| 5 | | | | |
| 6 | | | | |
| 7 | | | | |

*(Format tabel ini digandakan untuk setiap surah uji pada sesi talaqqi eksperimen)*

---

## 4. Format Rekapitulasi Data untuk Uji Statistik Skripsi (Bab 4)

Data dari lembar di atas akan diinput ke dalam format tabular digital (CSV / Excel) untuk dihitung metrik komparasi algoritma:

```csv
student_id,level,surah_no,verse_no,word_index,word_arabic,expert_label,system_raw_levenshtein,system_weighted_levenshtein,is_match
SISWA-P01,pemula,1,1,1,بِسْمِ,passed,passed,passed,TRUE
SISWA-P01,pemula,1,1,3,ٱلرَّحْمَٰنِ,makhrajError,passed,makhrajError,TRUE
SISWA-M02,menengah,112,1,1,قُلْ,tajweedWarn,makhrajError,tajweedWarn,TRUE
```

### Formula Pengujian Validitas di Bab 4:
1. **Akurasi Klasifikasi Sistem vs Ustadz**:
   $$\text{Akurasi} = \frac{\text{Jumlah Kata dengan Keputusan Sistem Cocok dengan Ustadz}}{\text{Total Seluruh Kata Uji}} \times 100\%$$
2. **Korelasi Spearman / Pearson ($r$)**:
   Mengukur derajat kesesuaian antara nilai persentase kelulusan sistem (*Similarity Score*) dengan peringkat kelulusan dari Ustadz ($r \ge 0.85$ menandakan korelasi sangat kuat).
3. **Confusion Matrix (Tabel Kontingensi 3x3)**:
   Menganalisis matriks prediksi:
   * *Actual Passed* vs *Predicted Passed*
   * *Actual Tajweed Warning* vs *Predicted Tajweed Warning*
   * *Actual Makhraj Error* vs *Predicted Makhraj Error*

---

## 5. Tanda Tangan Validasi Instrumen

Menyatakan bahwa lembar instrumen ini telah ditinjau dan disetujui sebagai instrumen acuan kebenaran (*Ground Truth*) evaluasi pelafalan Al-Qur'an:

Kuningan, ____________________ 2026  
**Penilai Ahli (Ustadz / Guru Tahfiz),**  



( ________________________________________ )  
*NIP / NIDN / No. Sertifikat Tahfiz*
