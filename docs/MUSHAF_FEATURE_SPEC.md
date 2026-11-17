# Spesifikasi Lengkap Fitur Mushaf (15-Baris Ayat Pojok & Tilawah AI)

Dokumen ini memetakan seluruh arsitektur, daftar fitur riil, interaksi pengguna, dan komponen teknis pada modul **Mushaf** (`lib/features/mushaf/`) aplikasi Sobat Ngaji.

---

## 1. Pintu Masuk: Gerbang Indeks Al-Qur'an (`QuranIndexScreen`)

Rute: `/mushaf`

Screen pertama saat tab Mushaf di bottom navigation dibuka. Dirancang dengan gaya Neo-Glassy dan tone santai modern.

### Fitur-Fitur Indeks:
1. **Header & Badge Standardisasi**:
   - Judul: "Al-Qur'an"
   - Badge info: "15 Baris" (Standar Kemenag RI / Madinah).
2. **Kartu Terakhir Dibaca (Resume Card)**:
   - Menampilkan surah dan nomor halaman yang terakhir kali dibuka oleh santri.
   - Tombol aksi panah cepat untuk langsung melompat ke pembaca mushaf (`MushafReaderScreen`) pada halaman terkait.
3. **Pencarian Terpadu (Unified Search Bar)**:
   - Input instan untuk mencari nama surah (latin maupun kaligrafi Arab), nomor juz (misal: "Juz 30"), atau nomor halaman langsung (1–604).
4. **Segmented Tab Bar (3 Mode Penelusuran)**:
   - **Tab 1: Surah (1–114)**:
     - Nomor urut surah.
     - Nama latin surah & terjemahan bahasa Indonesia (misal: *Al-Baqarah • Sapi Betina*).
     - Kaligrafi nama Arab surah (font LPMQ Isep Misbah).
     - Info jumlah ayat dan halaman awal surah.
   - **Tab 2: Juz (1–30)**:
     - Daftar 30 juz berurutan.
     - Nama surah dan nomor ayat pembuka setiap juz.
     - Halaman awal juz dengan tombol lompat langsung.
   - **Tab 3: Halaman (1–604)**:
     - Grid visual seluruh lembaran mushaf dari halaman 1 (Al-Fatihah) hingga 604 (An-Nas).
     - Indikator nomor halaman dan penanda juz.

---

## 2. Layar Pembaca Mushaf Penuh (`MushafReaderScreen`)

Rute: `/mushaf/reader?page=:pageNumber`

Layar pembaca mushaf imersif *edge-to-edge* berformat Mushaf Ayat Pojok 15-baris fitted slot.

### A. Format Tata Letak 15-Baris Kemenag RI
* **Zero Vertical Scroll**: 1 halaman penuh terkunci pas dalam 1 viewport tanpa scrolling ke bawah.
* **15 Baris Standar**: Seluruh teks Al-Qur'an dibagi tepat ke dalam 15 baris per halaman.
* **Ayat Pojok**: Setiap akhir halaman diakhiri oleh akhir ayat tepat di ujung kanan bawah baris ke-15.
* **Canonical Centered Lines**: Garis tengah khusus untuk format non-penuh, seperti Surah Al-Fatihah (halaman 1), awal Al-Baqarah (halaman 2), dan akhir surah-surah pendek Juz 30 (halaman 602, 603, 604).
* **Surah Header & Basmalah**: Ornamen bingkai surah emas khas Kemenag dan kaligrafi Basmalah otomatis disisipkan di baris pembuka surah baru.

### B. Engine Kaligrafi & Rasm Utsmani (`MushafPageTextView`)
* **Font Resmi Kemenag LPMQ Isep Misbah**:
  - Di-bootstrap secara dinamis ke engine Flutter via `LpmqFontBootstrap`.
  - Kaligrafi solid hitam pekat (bukan garis berongga atau outline tipis).
  - Eliminasi bug escape karakter Unicode Kemenag (pembersihan otomatis tanda `\u06DD` agar tidak muncul bulatan bertitik / dotted circle).
* **Ligature Preservation (HarfBuzz Native)**:
  - Teks Arab dirender menggunakan `Text.rich` dan `splitWordIntoLetterClusters`.
  - Memungkinkan pewarnaan tajwid dan highlight huruf per karakter **tanpa merusak sambungan kaligrafi (ligatur)**.
* **Tanda Rasm Lengkap**:
  - Tanda Waqaf mandiri (مـ, قلى, ج, صلى, لا, ∴).
  - Tanda bendera Mad (`ٓ`), Mim Iqlab (`ۢ`), Hamzah Wasla (`ٱ`), Alif Khanjariyyah (`ٰ`), dan Rub el Hizb (`۞`).

### C. Mode Baca Imersif (Focus Mode)
* **Single-Tap Toggle**: Mengetuk area kosong pada halaman mushaf akan menyembunyikan/menampilkan Top Bar dan Floating Bottom Bar secara mulus.
* **Navigasi RTL (Kanan ke Kiri)**: Menggeser layar dari kiri ke kanan untuk maju ke halaman berikutnya, sesuai adab dan arah membaca mushaf Arab asli.
* **Scroll Physics Lock**: Swipe horizontal otomatis dinonaktifkan saat tilawah AI sedang aktif agar user fokus membaca tanpa takut layar bergeser.

### D. Interaksi Kata & Pop-Up Edukasi Tajwid
* **Mode Normal (Membaca Mandiri)**:
  - User mengetuk sembarang kata Arab $\rightarrow$ Muncul **Floating Word Bubble** di bagian bawah.
  - Menampilkan:
    - Kaligrafi kata terpilih.
    - Nama hukum tajwid yang berlaku pada kata tersebut (misal: *Mad Wajib Muttasil*, *Idgham Bighunnah*, *Ikhfa Haqiqi*).
    - Penjelasan kaidah hukum dan cara membacanya.
    - Tombol putar audio murottal qari khusus untuk kata tersebut (`word.audioUrl`).
* **Mode Pasca-Tilawah (Review Hasil)**:
  - User mengetuk kata yang disorot warna Kuning atau Merah $\rightarrow$ Muncul **WordDetailSheet**.
  - Menampilkan:
    - Target fonem rujukan vs fonem yang diucapkan user.
    - Catatan talaqqi makhraj huruf (misal: *"Huruf ح kurang bersih, terdengar seperti خ"*).
    - Audio rujukan qari untuk ditiru.

### E. Fitur Tambahan & Pengaturan Tampilan
* **Quick Jump Sheet**: Modal cepat dari Top Bar untuk mengetik nomor halaman (1–604) atau memilih Juz (1–30).
* **Audio Murottal Qari**: Tombol dengarkan murottal qari (Syaikh Misyari Rasyid) per halaman.
* **Display Settings Sheet**:
  - Sakelar toggle otomatis pewarnaan hukum tajwid (`isTajweedAuto`).
  - Panduan interaktif arti tanda-tanda waqaf.
  - Pita legenda warna tajwid (Mad = Merah, Ghunnah = Amber, Ikhfa = Hijau, Idgham = Biru).

---

## 3. Engine Tilawah Kontinyu Halaman Penuh (`PageReadingController`)

Fitur utama AI Talaqqi di halaman mushaf yang beroperasi sepenuhnya secara lokal di perangkat santri (*on-device speech recognition*).

### A. Siklus Sesi Tilawah
1. User menekan tombol kapsul **\"Mulai Latihan\"** di floating bottom bar.
2. Mikrofon HP aktif merekam audio 16kHz WAV PCM.
3. Tombol berubah menjadi warna merah **\"Berhenti\"** dengan animasi gelombang suara mini live (`_MiniWaveVisualizer`).
4. User membaca teks dari baris 1 hingga baris 15 secara mengalir.
5. Tombol ditekan **\"Berhenti\"** atau pembacaan mencapai kata terakhir halaman:
   - Sesi diselesaikan $\rightarrow$ Metrik dihitung $\rightarrow$ Modal ringkasan muncul.
   - Tombol berubah menjadi warna hijau **\"Latihan Ulang\"**.

### B. Mekanisme Sequence Alignment & Pelacakan Kursor Live
* **Sliding Window 8 Kata**: Kursor melacak audio dalam horizon 8 kata aktif, menjamin perpindahan halus lintas baris dan lintas ayat tanpa terjebak di tanda waqaf.
* **Kursor Biru Safir**: Kata yang sedang dibaca diberi highlight biru safir lembut (`#DBEAFE`).
* **Penolakan Noise & Suara Ngasal**:
  - Input dengan similarity $< 35\%$ ditahan sebagai `pending`.
  - Kursor terkunci dan **tidak akan melompat** jika pengguna hanya bernapas keras, mengucap *\"aaaa\"*, atau diam.
* **Pewarnaan Kata Real-time**:
  - **Hijau (`passed`)**: Similarity $\ge 85\%$ atau prefix cocok.
  - **Kuning (`tajweedWarn`)**: Similarity $60\%–84\%$ (kesalahan panjang mad atau harakat).
  - **Merah (`makhrajError`)**: Similarity $35\%–59\%$ (kesalahan makhraj konsonan).

### C. Proteksi Navigasi (`PopScope` & `DiscardRecitationDialog`)
* Saat tilawah aktif, tombol kembali (back button hardware/AppBar) dicegah keluar langsung.
* Muncul dialog konfirmasi: *"Batalkan sesi tilawah? Progres bacaan halaman ini tidak akan tersimpan."*

---

## 4. Modal Ringkasan Tilawah Halaman (`PageRecitationSummarySheet`)

Muncul otomatis saat pembacaan selesai, menyajikan evaluasi talaqqi komprehensif:

1. **Header Alhamdulillah**: Status keberhasilan, nama surah, dan nomor halaman.
2. **Skor Komposit (0–100)**: Dihitung dari bobot CER (40%), PER (40%), dan WER (20%).
3. **Kartu Durasi & Coverage**:
   - Total waktu membaca (menit:detik).
   - Persentase kelengkapan halaman (coverage $0–100\%$).
4. **Metrik Evaluasi Empiris (Data Penelitian Skripsi)**:
   - **CER (Character Error Rate)**: Persentase kesalahan karakter rasm.
   - **PER (Phoneme Error Rate)**: Persentase deviasi fonem makhraj.
   - **WER (Word Error Rate)**: Rasio kata yang perlu dicek/diulang.
   - **Latensi ASR (ms)**: Kecepatan inferensi lokal Zipformer.
5. **Daftar Kata Perlu Dilatih Ulang (Failed Words Carousel)**:
   - Menampilkan kata-kata berstatus Kuning & Merah lengkap dengan fonem target vs terdeteksi.
6. **Aksi Pasca-Tilawah**:
   - **Tutup / Review di Teks**: Sheet ditutup, **pewarnaan hijau/kuning/merah tetap bertahan di teks mushaf 15-baris** sehingga user bisa bebas mengklik kata untuk inspeksi mendalam.
   - **Lanjut Halaman Berikutnya**: Me-reset sesi evaluasi dan langsung membuka halaman berikutnya.
