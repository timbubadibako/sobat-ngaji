-- =============================================================================
-- SEED DATA: 6 KURIKULUM LATIHAN BERJENJANG (3 TAHAP PER KATEGORI = 18 ITEMS)
-- Sobat Ngaji Database Schema (PostgreSQL 17)
-- =============================================================================

insert into public.practice_items (
  id, surah_name, surah_number, ayah_label, ayah_number_start, ayah_number_end,
  arabic_name, arabic_text, translation, latin_hint, focus, level,
  estimated_minutes, reference_audio_url, reciter, is_daily, tags
) values

-- -----------------------------------------------------------------------------
-- 1. KATEGORI: DAILY TARGET (Latihan Harian / Target Hari Ini)
-- Tag: category_daily. Tahapan: step_1, step_2, step_3
-- -----------------------------------------------------------------------------
(
  'daily_ad_dhuha_1', 'Ad-Dhuha', 93, 'Ayat 1–3', 1, 3,
  'الضحى', 'وَالضُّحَىٰ ۝ وَاللَّيْلِ إِذَا سَجَىٰ ۝ مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ',
  'Demi waktu duha, dan malam apabila telah sunyi, Tuhanmu tidak meninggalkanmu.',
  'Wad-duhaa. Wal-laili idzaa sajaa. Maa wadda''aka robbuka wa maa qolaa.',
  'Huruf Dhad & Ya Layyin', 'beginner', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/093001.mp3',
  'Syaikh Mishary Rashid', true,
  array['category_daily', 'step_1', 'daily', 'juz30']
),
(
  'daily_ad_dhuha_2', 'Ad-Dhuha', 93, 'Ayat 4–6', 4, 6,
  'الضحى', 'وَلَلْآخِرَةُ خَيْرٌ لَّكَ مِنَ الْأُولَىٰ ۝ وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰ ۝ أَلَمْ يَجِدْكَ يَتِيمًا فَآوَىٰ',
  'Dan sungguh, yang kemudian itu lebih baik bagimu daripada yang permulaan.',
  'Wa lal-aakhirotu khoirul laka minal-uulaa. Wa lasaufa yu''thiika robbuka fatardhoo.',
  'Tafkhim Ra & Mad Badal', 'intermediate', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/093004.mp3',
  'Syaikh Mishary Rashid', true,
  array['category_daily', 'step_2', 'daily', 'juz30']
),
(
  'daily_ad_dhuha_3', 'Ad-Dhuha', 93, 'Ayat 7–11', 7, 11,
  'الضحى', 'وَوَجَدَكَ ضَالًّا فَهَدَىٰ ۝ وَوَجَدَكَ عَائِلًا فَأَغْنَىٰ ۝ فَأَمَّا الْيَتِيمَ فَلَا تَقْهَرْ',
  'Dan Dia mendapatimu sebagai seorang yang bingung, lalu Dia memberikan petunjuk.',
  'Wa wajadaka dhoollan fahadaa. Wa wajadaka ''aaa-ilan fa-aghnaa.',
  'Mad Lazim Kilmi & Ghunnah Mim', 'advanced', 6,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/093007.mp3',
  'Syaikh Mishary Rashid', true,
  array['category_daily', 'step_3', 'daily', 'juz30']
),

-- -----------------------------------------------------------------------------
-- 2. KATEGORI: TAHSIN HARAKAT & MAD (Ketukan Panjang & Presisi Nada)
-- Tag: category_tahsin. Tahapan: step_1, step_2, step_3
-- -----------------------------------------------------------------------------
(
  'tahsin_an_nasr_1', 'An-Nasr', 110, 'Ayat 1–3', 1, 3,
  'النصر', 'إِذَا جَاءَ نَصْرُ اللَّهِ وَالْفَتْحُ ۝ وَرَأَيْتَ النَّاسَ يَدْخُلُونَ فِي دِينِ اللَّهِ أَفْوَاجًا',
  'Apabila telah datang pertolongan Allah dan kemenangan, dan engkau melihat manusia berbondong-bondong.',
  'Idzaa jaaa-a nashrulloohi wal-fath. Wa ro-aitan-naasa yadkhuluuna fii diinillaahi afwaajaa.',
  'Mad Wajib Muttashil 4-5 Harakat', 'beginner', 4,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/110001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tahsin', 'step_1', 'mad', 'juz30']
),
(
  'tahsin_al_insyirah_1', 'Al-Insyirah', 94, 'Ayat 1–4', 1, 4,
  'الشرح', 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ ۝ وَوَضَعْنَا عَنكَ وِزْرَكَ ۝ الَّذِي أَنقَضَ ظَهْرَكَ',
  'Bukankah Kami telah melapangkan dadamu (Muhammad)? dan Kami pun telah menurunkan bebanmu.',
  'Alam nasyroh laka shodrok. Wa wadho''naa ''anka wizrok. Alladzii anqodho zhohrok.',
  'Hams Syin & Ikhfa Nun Mati', 'intermediate', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/094001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tahsin', 'step_2', 'mad', 'juz30']
),
(
  'tahsin_al_qadr_1', 'Al-Qadr', 97, 'Ayat 1–5', 1, 5,
  'القدر', 'إِنَّا أَنزَلْنَاهُ فِي لَيْلَةِ الْقَدْرِ ۝ وَمَا أَدْرَاكَ مَا لَيْلَةُ الْقَدْرِ',
  'Sesungguhnya Kami telah menurunkannya (Al-Qur''an) pada malam kemuliaan.',
  'Innaaa anzalnaahu fii lailatil-qodr. Wa maaa adrooka maa lailatul-qodr.',
  'Mad Jaiz Munfashil & Ra Tarqiq', 'advanced', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/097001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tahsin', 'step_3', 'mad', 'juz30']
),

-- -----------------------------------------------------------------------------
-- 3. KATEGORI: LATIHAN MAKHRAJ (Artikulasi Huruf Tenggorokan & Lidah)
-- Tag: category_makhraj. Tahapan: step_1, step_2, step_3
-- -----------------------------------------------------------------------------
(
  'makhraj_at_tin_1', 'At-Tin', 95, 'Ayat 1–4', 1, 4,
  'التين', 'وَالتِّينِ وَالزَّيْتُونِ ۝ وَطُورِ سِينِينَ ۝ وَهَٰذَا الْبَلَدِ الْأَمِينِ ۝ لَقَدْ خَلَقْنَا الْإِنسَانَ فِي أَحْسَنِ تَقْوِيمٍ',
  'Demi buah Tin dan Zaitun, demi gunung Sinai, dan negeri yang aman ini.',
  'Wat-tiini waz-zaituun. Wa thuuri siiniin. Wa haadzal-baladil-amiin. Laqod kholaqnal-insaana fii ahsani taqwiim.',
  'Makhraj Al-Halq: Ha & Kha', 'beginner', 4,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/095001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_makhraj', 'step_1', 'makhraj', 'juz30']
),
(
  'makhraj_al_humazah_1', 'Al-Humazah', 104, 'Ayat 1–4', 1, 4,
  'الهمزة', 'وَيْلٌ لِّكُلِّ هُمَزَةٍ لُّمَزَةٍ ۝ الَّذِي جَمَعَ مَالًا وَعَدَّدَهُ ۝ يَحْسَبُ أَنَّ مَالَهُ أَخْلَدَهُ',
  'Celakalah bagi setiap pengumpat dan pencela, yang mengumpulkan harta dan menghitung-hitungnya.',
  'Wailul likulli humazatil lumazah. Alladzii jama''a maalaw wa ''addadah. Yahsabu anna maalahuuu akhladah.',
  'Makhraj Ha Besar vs Ha Kecil', 'intermediate', 4,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/104001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_makhraj', 'step_2', 'makhraj', 'juz30']
),
(
  'makhraj_al_adiyat_1', 'Al-''Adiyat', 100, 'Ayat 1–5', 1, 5,
  'العاديات', 'وَالْعَادِيَاتِ ضَبْحًا ۝ فَالْمُورِيَاتِ قَدْحًا ۝ فَالْمُغِيرَاتِ صُبْحًا ۝ فَأَثَرْنَ بِهِ نَقْعًا',
  'Demi kuda perang yang berlari kencang terengah-engah, dan memercikkan bunga api.',
  'Wal-''aadiyaati dhobhaa. Fal-muuriyaati qodhaa. Fal-mughiirooti shubhaa.',
  'Makhraj Isti''la: Shad & Dhad', 'advanced', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/100001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_makhraj', 'step_3', 'makhraj', 'juz30']
),

-- -----------------------------------------------------------------------------
-- 4. KATEGORI: TILAWAH MANDIRI (Dengung Ghunnah, Ikhfa, & Idgham)
-- Tag: category_tilawah. Tahapan: step_1, step_2, step_3
-- -----------------------------------------------------------------------------
(
  'tilawah_al_falaq_1', 'Al-Falaq', 113, 'Ayat 1–5', 1, 5,
  'الفلق', 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ',
  'Katakanlah, "Aku berlindung kepada Tuhan yang menguasai subuh, dari kejahatan apa yang diciptakan."',
  'Qul a''uudzu birobbil-falaq. Min syarri maa kholaq. Wa min syarri ghoosiqin idzaa waqob.',
  'Ikhfa Haqiqi & Dengung Ghunnah', 'beginner', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/113001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tilawah', 'step_1', 'tilawah', 'juz30']
),
(
  'tilawah_an_nas_1', 'An-Nas', 114, 'Ayat 1–6', 1, 6,
  'الناس', 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
  'Katakanlah, "Aku berlindung kepada Tuhannya manusia, Raja manusia, Sembahan manusia."',
  'Qul a''uudzu birobbin-naas. Malikin-naas. Ilaahin-naas. Min syarril-waswaasil-khonnaas.',
  'Ghunnah Musyaddadah Nun', 'intermediate', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/114001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tilawah', 'step_2', 'tilawah', 'juz30']
),
(
  'tilawah_al_masad_1', 'Al-Masad', 111, 'Ayat 1–5', 1, 5,
  'المسد', 'تَبَّتْ يَدَا أَبِي لَهَبٍ وَتَبَّ ۝ مَا أَغْنَىٰ عَنْهُ مَالُهُ وَمَا كَسَبَ ۝ سَيَصْلَىٰ نَارًا ذَاتَ لَهَبٍ',
  'Binasalah kedua tangan Abu Lahab dan benar-benar binasa dia! Tidaklah berguna baginya hartanya.',
  'Tabbat yadaaa abii lahabiw watabb. Maa aghnaa ''anhu maaluhuu wa maa kasab.',
  'Idgham Bighunnah & Qalqalah Kubra', 'advanced', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/111001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tilawah', 'step_3', 'tilawah', 'juz30']
),

-- -----------------------------------------------------------------------------
-- 5. KATEGORI: DAILY QIRA (Tartil Kelancaran & Nafas Panjang)
-- Tag: category_tartil. Tahapan: step_1, step_2, step_3
-- -----------------------------------------------------------------------------
(
  'tartil_al_fatihah_1', 'Al-Fatihah', 1, 'Ayat 1–4', 1, 4,
  'الفاتحة', 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ',
  'Dengan nama Allah Yang Maha Pengasih lagi Maha Penyayang. Segala puji bagi Allah, Tuhan seluruh alam.',
  'Bismillaahir-rohmaanir-rohiim. Al-hamdu lillaahi robbil-''aalamiin. Ar-rohmaanir-rohiim. Maaliki yaumid-diin.',
  'Tartil & Sinkronisasi Waqaf Ibtida', 'beginner', 4,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/001001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tartil', 'step_1', 'fatihah']
),
(
  'tartil_al_fatihah_2', 'Al-Fatihah', 1, 'Ayat 5–7', 5, 7,
  'الفاتحة', 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
  'Hanya kepada Engkaulah kami menyembah dan hanya kepada Engkaulah kami memohon pertolongan.',
  'Iyyaaka na''budu wa iyyaaka nasta''iin. Ihdinash-shiroothol-mustaqiim. Shiroothol-ladziina an''amta ''alaihim.',
  'Kontinuitas Nafas & Mad Lazim', 'intermediate', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/001005.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tartil', 'step_2', 'fatihah']
),
(
  'tartil_al_mulk_1', 'Al-Mulk', 67, 'Ayat 1–3', 1, 3,
  'الملك', 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ ۝ الَّذِي خَلَقَ الْمَوْتَ وَالْحَيَاةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًا',
  'Mahasuci Allah yang di tangan-Nyalah segala kerajaan, dan Dia Mahakuasa atas segala sesuatu.',
  'Tabaarokal-ladzii biyadihil-mulku wa huwa ''alaa kulli syai-in qodiir.',
  'Tartil Ritme & Keselarasan Huruf', 'advanced', 6,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/067001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_tartil', 'step_3']
),

-- -----------------------------------------------------------------------------
-- 6. KATEGORI: EVALUASI AKUSTIK (Pantulan Qalqalah & Karakter Akustik)
-- Tag: category_akustik. Tahapan: step_1, step_2, step_3
-- -----------------------------------------------------------------------------
(
  'akustik_al_ikhlas_1', 'Al-Ikhlas', 112, 'Ayat 1–4', 1, 4,
  'الإخلاص', 'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
  'Katakanlah (Muhammad), "Dialah Allah, Yang Maha Esa. Allah tempat meminta segala sesuatu."',
  'Qul huwalloohu ahad. Alloohush-shomad. Lam yalid wa lam yuulad. Wa lam yakul-lahuu kufuwan ahad.',
  'Qalqalah Kubra Waqaf: Dal & Ba', 'beginner', 4,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/112001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_akustik', 'step_1', 'qalqalah', 'juz30']
),
(
  'akustik_al_brouj_1', 'Al-Buruj', 85, 'Ayat 1–4', 1, 4,
  'البروج', 'وَالسَّمَاءِ ذَاتِ الْبُرُوجِ ۝ وَالْيَوْمِ الْمَوْعُودِ ۝ وَشَاهِدٍ وَمَشْهُودٍ ۝ قُتِلَ أَصْحَابُ الْأُخْدُودِ',
  'Demi langit yang mempunyai gugusan bintang, dan hari yang dijanjikan, dan yang menyaksikan.',
  'Was-samaaa-i dzaatil-buruuj. Wal-yaumil-maw''uud. Wa syaahidiw wa masyhuud.',
  'Qalqalah Kubra Jim & Dal', 'intermediate', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/085001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_akustik', 'step_2', 'qalqalah', 'juz30']
),
(
  'akustik_ath_thariq_1', 'Ath-Thariq', 86, 'Ayat 1–5', 1, 5,
  'الطارق', 'وَالسَّمَاءِ وَالطَّارِقِ ۝ وَمَا أَدْرَاكَ مَا الطَّارِقُ ۝ النَّجْمُ الثَّاقِبُ ۝ إِن كُلُّ نَفْسٍ لَّمَّا عَلَيْهَا حَافِظٌ',
  'Demi langit dan yang datang pada malam hari, tahukah kamu apakah yang datang pada malam hari itu?',
  'Was-samaaa-i wath-thooriq. Wa maaa adrooka math-thooriq. An-najmuts-tsaaqib.',
  'Qalqalah Sughra vs Kubra: Qaf', 'advanced', 5,
  'https://everyayah.com/data/Mishary_Rashid_Alafasy_128kbps/086001.mp3',
  'Syaikh Mishary Rashid', false,
  array['category_akustik', 'step_3', 'qalqalah', 'juz30']
)

on conflict (id) do update set
  surah_name = excluded.surah_name,
  surah_number = excluded.surah_number,
  ayah_label = excluded.ayah_label,
  ayah_number_start = excluded.ayah_number_start,
  ayah_number_end = excluded.ayah_number_end,
  arabic_name = excluded.arabic_name,
  arabic_text = excluded.arabic_text,
  translation = excluded.translation,
  latin_hint = excluded.latin_hint,
  focus = excluded.focus,
  level = excluded.level,
  estimated_minutes = excluded.estimated_minutes,
  reference_audio_url = excluded.reference_audio_url,
  reciter = excluded.reciter,
  is_daily = excluded.is_daily,
  tags = excluded.tags,
  updated_at = now();
