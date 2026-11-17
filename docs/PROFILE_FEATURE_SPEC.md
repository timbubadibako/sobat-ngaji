# Spesifikasi Modul Profil & Kustomisasi Avatar DiceBear Fun-Emoji

Dokumen ini mendefinisikan arsitektur antarmuka modul **Profil** (`lib/features/profile/`), sistem pemilihan avatar ilustrasi **DiceBear Fun-Emoji** (konsisten dengan Home Screen), penjenjangan tingkat kemahiran tahsin (*Progression Tier System*), serta sinkronisasi avatar ke seluruh aplikasi tanpa karakter emoji mentah.

---

## 1. Antarmuka Profil Neo-Glassy (Zero Emoji UI)

Sesuai aturan desain (Anti-AI-Slop & Guardrails), **antarmuka dilarang menggunakan karakter unicode emoji** (`👳‍♂️`, `🧕`, `🔥`, dll.) pada tombol, label, maupun badge. Seluruh ikonografi menggunakan SVG/vektor Material bersih (`lucide`/`material-icons`) dan tipografi berbobot.

Layar Profil dibungkus dengan `NeoGlassyAmbientBackground` dengan kartu Glassy transparan 94%:

```
┌────────────────────────────────────────────────────────┐
│  (Ambient Soft-Violet & Cobalt Glow)                   │
│  PROFIL AKUN                                           │
│                                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │  ┌──────────┐                                    │  │
│  │  │ DiceBear │  Alya Nurul                        │  │
│  │  │Fun-Emoji │  Mahir • Level 3                   │  │
│  │  │  Avatar  │  alya@example.com                  │  │
│  │  └──────────┘                                    │  │
│  │  [ Ubah Karakter Avatar ] (Tombol Pill Glassy)    │  │
│  ├──────────────────────────────────────────────────┤  │
│  │  • 5 Hari Beruntun   • 18 Sesi   • 85% Rata-rata │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  TARGET & PREFERENSI TILAWAH                           │
│  ┌──────────────────────────────────────────────────┐  │
│  │ Target Harian : 15 Menit / 1 Halaman             │  │
│  │ Pengingat     : Setiap Ba'da Maghrib (18:30)     │  │
│  │ Qari Referensi: Syaikh Misyari Rasyid            │  │
│  │ Tampilan Teks : Kaligrafi Rasm Utsmani (LPMQ)    │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  PENGATURAN SISTEM                                     │
│  ┌──────────────────────────────────────────────────┐  │
│  │ Keamanan & Kata Sandi                            │  │
│  │ Mode Offline (604 Halaman Tersimpan)             │  │
│  │ Tentang Sobat Ngaji                              │  │
│  │ Keluar Akun                                      │  │
│  └──────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────┘
```

---

## 2. Sistem Pemilihan Avatar Ilustrasi: DiceBear Fun-Emoji

Bukan memilih karakter emoji OS, melainkan memilih karakter ilustrasi **DiceBear `fun-emoji`** (format PNG/SVG beresolusi tinggi dengan palet warna selaras `Neo-Studio`):

```
API Format:
https://api.dicebear.com/10.x/fun-emoji/png?seed={seedName}&size=128
```

### A. Modal Pemilihan Avatar (`FunEmojiPickerSheet`)
Membuka bottom sheet modal ketika santri menekan kartu avatar atau tombol *"Ubah Karakter Avatar"*:

```
┌────────────────────────────────────────────────────────┐
│  PILIH KARAKTER AVATAR                            [✕]  │
│  Pilih persona ekspresi yang mewakili belajarmu        │
│                                                        │
│  Koleksi Ekspresi Fun-Emoji (DiceBear)                │
│  ┌─────┐  ┌─────┐  ┌─────┐  ┌─────┐  ┌─────┐           │
│  │Rayyan│ │Baraka│ │ Amal │ │Farhan│ │Amina │           │
│  └─────┘  └─────┘  └─────┘  └─────┘  └─────┘           │
│  ┌─────┐  ┌─────┐  ┌─────┐  ┌─────┐  ┌─────┐           │
│  │Nadia│  │ Safa │ │ Zayd │ │Kareem│ │ Hadi │           │
│  └─────┘  └─────┘  └─────┘  └─────┘  └─────┘           │
│                                                        │
│  Identitas Klasik Sobat Ngaji                          │
│  ┌──────────┐                                          │
│  │  صـڠ     │ Monogram Kaligrafi Shod-Nga              │
│  │ (Kufi)   │ (Simbol Brand Resmi Electric Cobalt)     │
│  └──────────┘                                          │
│                                                        │
│  [ Pasang Karakter ]                                   │
└────────────────────────────────────────────────────────┘
```

### B. Daftar Seed Karakter Terkurasi:
1. **Rayyan** (Ekspresi fokus, mata bulat berbinar, ramah)
2. **Baraka** (Ekspresi tersenyum hangat, tenang)
3. **Amal** (Ekspresi antusias, ceria)
4. **Farhan** (Ekspresi bahagia, percaya diri)
5. **Amina** (Ekspresi santai, bijak)
6. **Nadia** (Ekspresi cerdas, ramah)
7. **Safa** (Ekspresi teduh, reflektif)
8. **Zayd** (Ekspresi tangguh, konsisten)
9. **Kareem** (Ekspresi optimis, terbuka)
10. **Hadi** (Ekspresi pembelajar tekun)
11. **Monogram `صـڠ`** (Fallback kaligrafi Reem Kufi Electric Cobalt)

### C. Efek Visual & Interaksi Pemilihan:
* **Item Aktif**: Border tebal `2.5 dp` warna Electric Cobalt (`#1A56FF`), latar kotak gradien sky-blue lembut (`#E0F2FE`), dan tanda centang verifikasi kecil di sudut kanan atas.
* **Fallback Offline**: Jika koneksi internet terputus saat memuat URL DiceBear, avatar otomatis menampilkan monogram kaligrafi `صـڠ` (Reem Kufi) tanpa memecah layout.

---

## 3. Tingkatan Kemahiran Talaqqi (Tanpa Titel Repetitif \"Santri\")

Menghindari pengulangan kata *"Santri"* di setiap jenjang. Digantikan dengan **terminologi kemahiran talaqqi & tahsin berbobot ilmiah** yang mencerminkan capaian pembelajaran riil santri:

| Tingkat | Gelar / Tingkatan | Deskripsi Kompetensi | Syarat Capaian | Token Warna Badge |
|---|---|---|---|---|
| **Level 1** | **Mubtadi'** | Fondasi Huruf & Makhraj Dasar | 0 – 2 Hari Streak | Slate (`#64748B`) |
| **Level 2** | **Mutawassith** | Kelancaran Harakat & Sukun | 3 – 6 Hari Streak | Teal Sejuk (`#0D9488`) |
| **Level 3** | **Mahir** | Ketepatan Tartil & Kaidah Tajwid | 7 – 13 Hari Streak | Electric Cobalt (`#1A56FF`) |
| **Level 4** | **Mumtaz** | Artikulasi Unggul & Stabil | 14 – 29 Hari Streak | Ungu Royal (`#7C3AED`) |
| **Level 5** | **Mutqin** | Fasih Sempurna & Istiqomah | $\ge 30$ Hari Streak | Emas Amber (`#D97706`) |

Format tampilan label di UI:
- **`Mubtadi' • Level 1`**
- **`Mutawassith • Level 2`**
- **`Mahir • Level 3`**
- **`Mumtaz • Level 4`**
- **`Mutqin • Level 5`**

---

## 4. Sinkronisasi Dua Arah ke Home Header (Live State Sync)

1. **Local Persist (Hive)**:
   - Nilai tersimpan: `user_avatar_seed` (String, misal `'Baraka'` atau `'shod_nga'`).
2. **State Management (Riverpod)**:
   - `avatarSeedProvider` mengamati perubahan.
   - Kotak avatar di `_NeoGlassyHeader` (`home_screen.dart`) langsung merender URL:
     `https://api.dicebear.com/10.x/fun-emoji/png?seed=${encodeComponent(seed)}&size=96`
   - Tidak memerlukan restart aplikasi atau fetch ulang data pengguna.
3. **Penyelarasan Gelar di Home**:
   - Fungsi `_resolveLevelLabel(streakDays)` di `home_screen.dart` langsung memetakan streak ke jenjang baru:
     - $\ge 30 \rightarrow$ `'Mutqin • Level 5'`
     - $\ge 14 \rightarrow$ `'Mumtaz • Level 4'`
     - $\ge 7 \rightarrow$ `'Mahir • Level 3'`
     - $\ge 3 \rightarrow$ `'Mutawassith • Level 2'`
     - $< 3 \rightarrow$ `'Mubtadi' • Level 1'`
