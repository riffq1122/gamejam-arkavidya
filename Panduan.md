# Panduan Proyek: Tidak Tertata Boga (GameVidia Arkavidia)

> Dokumen konteks proyek untuk tim (dan asisten AI). Bagian bertanda **[TBD]** masih dibahas tim, jadi jangan dianggap final.
> Terakhir diperbarui: 5 Desember 2026.

---

## 1. Ringkasan

- **Kompetisi:** GameVidia (Arkavidia), tema **"Back to Basics"**, durasi pengembangan 10 hari.
- **Judul:** *Tidak Tertata Boga* (dulu *Cooking Burn*; nama exe `TidakTertataBoga.exe`, diatur di `export_presets.cfg`).
- **Engine:** Godot 4.7, **GDScript**, 2D, renderer **Compatibility** (supaya export web lancar).
- **Target export:** Web (HTML5, itch.io) + Windows.
- **Genre:** cooking/kitchen action seperti *Overcooked*, tetapi **single player** dan **hanya di dalam dapur**.
- **Istilah di layar game:** "resep dasar" ditulis **"resep"** saja (mis. "Sajikan sesuai resep", "Bahan (Resep)", "Sesuai resep: 3"). Di dokumen ini "resep dasar" tetap dipakai sebagai istilah desain.
- **Pitch:** *"Bosmu tidak bisa masak dan menyuruhmu membuat menu aneh-aneh. Pelangganmu hanya ingin makanan yang enak. Turuti bos, atau kembali ke resep dasar?"*

### Kaitan dengan tema (WAJIB terasa di gameplay)
Setiap pesanan punya **dilema**:
- **Ikuti permintaan bos** (variasi aneh, misalnya sop dengan wortel diganti timun) → **jarum bergeser ke kanan (Bos)**: bos senang, pelanggan kurang suka.
- **Masak resep dasar / aslinya** ("back to basics") → **jarum bergeser ke kiri (Pelanggan)**: pelanggan senang, bos kesal.

Pemain menjaga **satu jarum tarik-tambang** sedekat mungkin dengan segmen **SEIMBANG** di tengah (lihat 7.3). Tidak ada target jumlah pesanan, tapi pesanan yang tidak selesai membuat rating anjlok (jarum loncat ke kanan). Jarum menyentuh **merah** (di luar zona aman) = kalah. Game-nya **endless**: waktu satu hari habis = transisi singkat berisi ringkasan hari itu, lalu langsung lanjut ke hari berikutnya, makin lama makin sulit, sampai pemain kalah (lihat 7.5). Jadi pemain harus selang-seling: kadang ikut bos, kadang kembali ke resep dasar.

---

## 2. Cara bekerja di proyek ini

- Programmer: Rafa (mahasiswa Informatika, masih baru di Godot).
- Kerjakan **bertahap, satu fitur per langkah**; pastikan tiap langkah bisa dijalankan sebelum lanjut.
- **Jelaskan singkat** kode yang ditulis (apa fungsinya, node apa, ditempel di mana, pengaturan Inspector yang perlu diubah), dalam Bahasa Indonesia.
- Pakai **static typing** GDScript (`var speed: float = 200.0`, `func foo() -> void`).
- Jangan menambah addon/plugin pihak ketiga, aset, atau font tanpa bertanya dulu.
- Jangan membuat aset art final. Pakai **placeholder** (lihat bagian 9).
- Sebelum refactor besar atau mengubah struktur folder, **tanya dulu**.
- **Jangan commit atau build/export** kecuali diminta.
- Kalau ada yang ambigu, tanyakan, jangan menebak diam-diam.

---

## 3. Status saat ini

| Milestone | Status |
|---|---|
| 1. Fondasi: `game.tscn`, layout dapur, player bergerak, collision | Selesai |
| 2. Ambil & taruh: sumber bahan, counter, tempat sampah, item dengan state | Selesai |
| 3. Proses: goreng & rebus (meteran), potong (adegan sendiri) & tumbuk (pop-up) | Selesai |
| 4. Piring & sajian: rak piring, merakit di piring, meja saji + bel | Selesai |
| 5. Data resep & pencocokan | Selesai |
| 6. Pesanan & bos: papan 3 tiket, kesabaran, modifier bos + kotak dialog bos di bawah layar | Selesai (tanpa "bos berubah pikiran") |
| 7. Jarum tarik-tambang (7 segmen + efek condong), endless (hari berganti otomatis), layar Game Over | Selesai (angka efek perlu playtest) |
| 8. Pelanggan spesial (Vlogger, Pejabat) | Selesai |
| 9. Minuman + Buku Resep | Selesai |
| 10. Hari/level, pause, audio, juice | 3 hari, pause, juice selesai. **Audio: sistem ada, file suara belum ada** |
| 11. Export web + Windows | Preset sudah ada, **belum di-build** (menunggu evaluasi tim) |
| 12. Tutorial interaktif sebelum Hari 1 (termasuk penjelasan jarum & bos) | Selesai |
| 13. Panci sup (Soup & Ramen), tumpahan + lantai licin | Selesai (gambar sup & genangan masih placeholder) |

Belum ada / ide lanjutan: event "bos berubah pikiran", gambar tahap olahan untuk bahan lain, sprite piring.

---

## 4. Layout dapur

Tampilan **top-down (depan-atas)**, satu layar penuh, kamera tetap. Layout diambil dari desain teman satu tim (versi 640×360 dikali 3 = 1920×1080), dengan stasiun & mekanik dari proyek ini.

```
+----------------------------------------------------------------------------------+
| [Buku Resep]  [bintang ▓▒░█░▒▓ wajah bos]  Hari / timer / efek condong  [Pause (Esc)] |  ← HUD
+----------------------------------------------------------------------------------+
| [cerobong] [PAPAN PESANAN] [JENDELA KASIR+BOS] [rak gantung] [RAK BAHAN] [PINTU] |
|                            [MEJA SAJI+bel][COUNTER][COUNTER][COUNTER]  [dispenser]|
| [GORENG]                                                               [MINUMAN] |
| [REBUS]                                                                          |
| [POTONG]                 [COUNTER][COUNTER][COUNTER]  ← meja pulau      [PIRING]  |
| [TUMBUK]                                                                          |
| [SAMPAH]                                              [PETI BAHAN]   [KULKAS]    |
+----------------------------------------------------------------------------------+
```

| Area | Isi |
|---|---|
| Dinding kiri | Goreng, Rebus, Potong, Tumbuk (Mashing), Tempat sampah |
| Dinding atas | Papan pesanan (maks. 3 tiket; E di depannya membuka pop-up bahan tiap pesanan aktif, resep dasar & versi bos), jendela kasir dengan bos (perintahnya muncul di kotak dialog bawah layar), meja saji + bel tepat di bawahnya, 3 counter |
| Tengah | Meja pulau: 3 counter yang bisa dipakai menaruh barang |
| Dinding kanan | Rak Bahan (nasi, mie), stasiun Minuman, rak piring, Peti Bahan (kentang, wortel, kol, timun), Kulkas (ayam, telur, mentega) |

- Sumber bahan sengaja di kanan dan stasiun masak di kiri: jarak ini (±2,5 detik jalan) membuat pemain merencanakan urutan kerja. Kalau playtest terasa terlalu jauh, opsi pertama: pindahkan Kulkas mendekati kompor.
- Posisi tiap node ada di `scenes/game.tscn` (node `Stations`).
- Nama stasiun **hanya muncul saat pemain menghadap stasiun itu** (label gelap di bagian bawah stasiun). Sumber bahan dan Minuman ikut menampilkan isinya. Di editor semua nama tetap terlihat.

---

## 5. Kontrol

| Aksi | Tombol | Nama aksi (Input Map) |
|---|---|---|
| Gerak (4 arah, tanpa diagonal; tombol terakhir yang menang) | WASD | `move_left`, `move_right`, `move_up`, `move_down` |
| Ambil / taruh / interaksi. Koki bisa membawa **maks. 2 barang** (ditumpuk di atas kepala; yang teratas dipakai duluan) | E atau Space | `interact` |
| Jatuhkan barang ke lantai (di depan; kalau menghadap stasiun/atas: di kaki). Minuman/sup bisa tumpah sedikit (7.7) | G | `drop` |
| Pungut barang dari lantai (badge "E" muncul di atas barang terdekat) | E saat tangan masih muat, dan tidak ada stasiun yang bisa dipakai | `interact` |
| Pilih bahan/minuman di pop-up pilihan | A / D pilih, E ambil, W / S tutup | (memakai aksi di atas) |
| Potong | A / D bergantian; E / W / S keluar | `move_left`, `move_right` |
| Tumbuk | E berulang; W / S / A / D keluar | `interact` |
| Buku Resep | R (atau tombol ikon buku; badge "R" di sampingnya) | `recipe_book` |
| Pause | Esc | `pause` |
| (Tes, hanya saat dijalankan dari editor) munculkan tiket Pawang Harimau / Kode Biru | F9 / F10 | (langsung di `game.gd`, bukan Input Map) |

Selama pop-up atau minigame aktif, player tidak bisa bergerak.

---

## 6. Bahan, proses, dan resep

### 6.1 Bahan
`ayam`, `nasi`, `mentega`, `kentang`, `timun`, `kol`, `wortel`, `telur`, `mie` (`data/ingredients/*.tres`). Minuman `es_teh` dan `jus_jeruk` juga memakai `IngredientData` (dengan `is_drink = true`).

| Bahan | Tahap yang bisa dicapai | Sumber |
|---|---|---|
| Ayam | potong, goreng, rebus | Kulkas |
| Kentang | potong, rebus, tumbuk | Peti Bahan |
| Kol | potong | Peti Bahan |
| Mentega | (mentah saja) | Kulkas |
| Mie | rebus | Rak Bahan |
| Nasi | goreng | Rak Bahan |
| Telur | goreng, rebus | Kulkas |
| Timun | potong, rebus | Peti Bahan |
| Wortel | potong, rebus | Peti Bahan |

### 6.2 State dan kualitas
- State: `RAW` → `CHOPPED` / `FRIED` / `BOILED` / `MASHED` (yang boleh per bahan ada di `allowed_states`).
- `prep_quality`: `PERFECT` / `MESSY` (dari potong & tumbuk).
- `doneness`: `UNDERCOOKED` / `COOKED` / `PERFECT` / `BURNT` (dari goreng & rebus).
- Pencocokan resep memakai `ingredient_id` + `state` (dan `doneness` bila modifier bos memintanya). Kualitas lain hanya mengubah besar kecilnya rating.
- Tiap tahap olahan memakai gambarnya sendiri kalau ada (`IngredientData.chopped_icon` / `fried_icon` / `boiled_icon` / `mashed_icon` / `burnt_icon`, gambar di `assets/kitchen_art/Background/Bahan matang/`). Sudah ada: ayam (mentah, potong, matang untuk goreng & rebus, gosong), telur ceplok & rebus, kentang tumbuk, nasi goreng. Tahap tanpa gambar = gambar mentah + **warna**; gosong tanpa `burnt_icon` = gambar tahapnya digelapkan. Tulisan kecil (Goreng/Rebus/...) tetap tampil di bawah ikon.

| Stasiun | Input | Output | Cara |
|---|---|---|---|
| Potong | bahan RAW | CHOPPED | **adegan potong layar penuh** (6.2.1) |
| Tumbuk | kentang BOILED | MASHED | pop-up kecil di samping stasiun (6.2.1) |
| Goreng | RAW/CHOPPED | FRIED | teflon di kompor: mentega dulu, lalu meteran kematangan pasif (6.2.2, 6.2.3) |
| Rebus | RAW (sayur sup dipotong dulu, tetap CHOPPED) | BOILED | panci berisi air (otomatis), 1 bahan atau satu sup utuh (6.2.4), meteran kematangan pasif (6.2.2) |
| Minuman | (pilih minuman) | gelas berisi | meteran tuang `[ Kurang | Pas | Tumpah ]` |

#### 6.2.1 Potong & tumbuk
- **Potong = adegan sendiri** (`scenes/ui/chop_scene.tscn`, `ChopScene`): overlay layar penuh seperti Buku Resep, berisi talenan besar, bahan diperbesar, pisau, tombol A/D yang menyala bergantian, dan bar progres. **Dapur tetap berjalan di belakang** (kompor bisa gosong, tiket bisa habis); muncul peringatan kalau ada masakan hampir gosong. HUD tetap di atas overlay. Gambar talenan dipotong ke bagian papannya saja (`AtlasTexture` dari `Talenan 3.png`), ikon bahan dipotong pinggiran kosongnya lalu diperbesar di atas kayu (kanan gagang), dan bahan yang panjang (tinggi > 1,5× lebar: wortel, timun) **ditidurkan** supaya garis potongnya melintang (`ChopScene.show_item`).
  - 6 potongan (`Balance.CHOP_CUTS`). Urutan salah = garis miring merah. Lebih dari 0 kesalahan (`CHOP_MAX_MISTAKES`) = `MESSY`.
  - Selesai → tulisan "Rapi!" / "Berantakan..." 0,8 detik, lalu kembali ke dapur. Keluar di tengah jalan menyimpan progres.
- **Tumbuk = pop-up kecil** (`StationMinigame`, mode `MASH`): tekan E 10 kali (`MASH_PRESSES`); bar turun pelan kalau berhenti. Selesai dalam 3 detik = `PERFECT`, lebih lama = `MESSY`.
- Hasil `MESSY` memberi efek chaos kecil (partikel + guncangan) dan sedikit mengurangi rating saat disajikan.

#### 6.2.2 Meteran kematangan (goreng & rebus)
- Pasif, bukan QTE. Pemain boleh pergi; bahan diangkat dengan `interact`.
- Zona: `[ Mentah | Matang | Gosong ]`, dengan pita kecil `PERFECT` di tengah zona Matang (`COOK_PERFECT_WINDOW`).
- Waktu bawaan per bahan (`IngredientData.cook_time_done` / `cook_time_burnt`): **matang detik 6, gosong detik 14**. Rebus dikali 1,3 (±7,8 / ±18,2). Bisa dibedakan per bahan lewat file `.tres`-nya.
- Peringatan (ikon berkedip + suara alarm `cook_warning`) mulai **2,5 detik** sebelum gosong (`COOK_WARNING_TIME`). Alarm langsung berhenti saat masakan diangkat atau sudah gosong (`AudioManager.stop_sfx`).
- Bahan gosong tetap di wajan sampai diangkat. Modifier bos tipe `DONENESS` bisa meminta `BURNT`.
- Rebus: selama ada bahan di panci, muncul gelembung air mendidih dan uap (partikel placeholder `CPUParticles2D` dari `CookingStation._make_particles`).
- Panci Rebus (baja, air biru, dua pegangan) digambar dari kode (`CookingStation.has_pot`, `_draw_pot`), seperti teflon. Sprite `Pot` lama di node Rebus hanya disembunyikan (`visible = false`); panci hiasan di Pulau2 tetap.

#### 6.2.3 Teflon & mentega (Goreng)
- Teflon **diam di kompor Goreng** (tidak bisa dibawa). Kompor Rebus sudah memakai panci berisi air; tidak perlu isi air.
- Urutan: bawa **mentega** dari Kulkas → E di kompor Goreng → mentega meleleh **2 detik** (`Balance.BUTTER_MELT_TIME`): kotak kuning di teflon mengecil jadi genangan minyak. Selama meleleh, bahan belum bisa dimasukkan → setelah kotak kuningnya hilang, masukkan bahan.
- Masak **tanpa mentega boleh**, tapi zona Matang menyusut ke 35% (`DRY_PAN_COOK_WINDOW`): ayam gosong di ±8,8 detik, bukan 14.
- Mentega habis setiap kali bahan diangkat; goreng berikutnya perlu mentega baru.
- Papan nama kompor menampilkan keadaannya: "Teflon (mentega dulu)" / "Mentega meleleh..." / "Teflon siap".
- Kode: `CookingStation.has_teflon` (dicentang hanya di node Goreng). Teflon dan mentega masih gambar placeholder dari kode (`_draw_teflon`).

#### 6.2.4 Panci sup (Soup & Ramen)
- Hidangan dengan `DishData.cooked_in_pot = true` (Soup, Ramen) dimasak **utuh di panci Rebus**: semua bahannya dimasukkan satu per satu. Aturannya: **Soup = semua bahan dipotong dulu** (ayam, wortel, kentang, kol / timun). **Ramen** = ayam dan wortel dipotong, mie dan telur dimasukkan utuh lalu ikut direbus. Bahan yang dipotong tetap berstatus potong di panci. Ayam utuh ditolak panci (tidak ada resep yang memakai ayam rebus utuh), jadi pemain tahu harus memotongnya dulu.
- **Soup dan Ramen bisa dimasak sejak Hari 1**, walau pesanannya baru muncul di Hari 2 (Soup) dan Hari 3 (Ramen) (`SoupRecipe.all_soups()`). Sup yang disajikan tanpa pesanan dihitung "salah".
- **Panci harus tahu menunya dulu.** Bahan pertama yang masuk ke panci kosong menentukan menu:
  - Kalau bahan itu hanya cocok untuk satu pilihan, menu langsung terpilih. Contoh: mie / telur → Ramen; timun potong → Soup.
  - Kalau cocok untuk beberapa pilihan, muncul **pop-up di atas panci** (sama seperti pop-up Kulkas): A / D pilih, E ambil, W / S batal. Contoh: ayam potong / wortel potong / kol potong → Soup / Ramen. **Yang dipesan hari itu ada di urutan pertama** (pop-up mulai di situ, jadi cukup E, E): ayam potong di Hari 2 → Soup dulu. Kentang potong → langsung Soup; kentang utuh → langsung "Rebus saja" (untuk Mashed Potato), tanpa pop-up.
  - "Rebus saja" hanya ditawarkan kalau ada hidangan lain hari itu yang memakai bahan itu direbus atau ditumbuk. Bahan yang tidak cocok dengan sup mana pun dan tidak dibutuhkan direbus **ditolak** panci (tanpa ikon E), mis. wortel / kol / timun mentah (harus dipotong dulu).
- Setelah menu dipilih, di atas panci tampil bahan yang masih kurang, misalnya "Soup: kurang Wortel (potong dulu), Kol (potong dulu)" dengan baris kedua "(mulai direbus setelah lengkap)". Versi bos dari menu itu juga diterima (mis. Soup pakai timun → "Soup (bos)").
- Panci hanya menerima bahan yang masih cocok dengan menu terpilih (resep dasar atau versi bos). Saat "Rebus saja", panci hanya berisi satu bahan, langsung direbus, lalu diangkat dengan tangan.
- **Sup baru mulai direbus setelah semua bahan masuk**: sebelum lengkap, tidak ada meteran, gelembung, atau suara, dan bahan tidak bisa gosong. Setelah lengkap, isi panci matang bersama dengan satu meteran. Sekali gosong, panci tetap gosong.
- Saat sup lengkap dimasak, air pelan-pelan berubah ke warna sup (`DishData.soup_color`, placeholder sampai ada gambar sup). Setelah matang, bahan tidak tampak lagi dan tulisan berubah menjadi "Soup jadi! Ambil dengan piring".
- Sup jadi hanya bisa diambil dengan **piring kosong** (E): semua bahan pindah ke piring, dan piring menampilkan ikon sup. Sebelum lengkap, E (saat tangan masih muat dan barang di tangan tidak bisa masuk) mengeluarkan bahan terakhir yang masuk; panci kosong = menu direset.
- Penilaian di Meja Saji tetap memakai bahan asli di piring, jadi aturan bos dan efek jarum tidak berubah.
- Buku Resep dan kartu "Resep baru" menambahkan catatan cara memasak di panci untuk sup.
- Kode: `CookingStation` (bagian panci: `_menu`, `_menu_options`, `_start_pot`, `_is_cooking`, `_show_soup`), `SoupRecipe` (`scripts/data/soup_recipe.gd`), dan pop-up `IngredientPicker.open_options()`. `PourStation` (Minuman) menaruh minuman lewat `_place_food()`.

### 6.3 Resep dasar (`data/dishes/*.tres`)

| Hidangan | Bahan |
|---|---|
| **Fried Chicken** | ayam (goreng) + nasi (mentega dipakai di teflon, bukan di piring) |
| **Fried Rice** | nasi (goreng) + ayam (goreng) + timun (potong) |
| **Mashed Potato** | kentang (tumbuk) + mentega |
| **Omelette** | telur (goreng) + kol (potong) |
| **Ramen** | mie (rebus) + telur (rebus) + ayam (potong) + wortel (potong), semua di panci (6.2.4) |
| **Soup** | ayam (potong) + wortel (potong) + kentang (potong) + kol (potong), semua di panci (6.2.4) |

### 6.4 Minuman
**Es Teh** dan **Jus Jeruk**, dituang di stasiun Minuman. Bisa dipesan sendiri atau bersama makanan (bonus rating kalau disajikan lengkap). Minuman baru cukup ditambah lewat data.

---

## 7. Pesanan, bos, dan rating

### 7.1 Pesanan
- Maks. **3 tiket** aktif. Tiket berisi: hidangan, minuman (opsional), permintaan bos (opsional), ikon pelanggan, timer kesabaran.
- Saat kesabaran tinggal < 25% (`Balance.ORDER_HURRY_RATIO`), tiket **berkedip merah dan bergoyang**, dan slot suara `order_hurry` berbunyi sekali.
- Saat tiket dengan permintaan bos masuk, **kotak dialog bos** muncul di tengah bawah layar (`scenes/ui/boss_bubble.tscn`, `BossBubble`, gambar `assets/ui/boss_bubble/bubble_with_nameplate.png`): papan nama **"Bos"**, potret wajah bos (`assets/character/bos.png`, dipotong ke wajah lewat `AtlasTexture` di `boss_bubble.tscn`; wajah kecil di samping jarum HUD tetap `assets/ui/meter/boss_*_face.png`), kalimatnya, dan baris petunjuk "Ikuti permintaannya: jarum ke kanan (Bos). Sajikan sesuai resep: jarum ke kiri (Pelanggan)." Tampil 10 detik (`Balance.BOSS_LINE_TIME`), lalu memudar. Kotak yang sama dipakai **pelanggan spesial** (7.4): kalau tiketnya datang, pelanggan bicara **lebih dulu** (potret, papan nama, satu kalimat acak dari `CustomerData.lines`, baris petunjuk = `bubble_hint`, satu baris singkat), lalu Bos menyusul kalau tiket itu juga punya permintaan bos. Kalimat yang datang saat kotak masih tampil menunggu giliran (tidak pernah saling timpa); kalimat yang menunggu dilewati kalau tiketnya sudah hilang dari papan (disajikan / pergi). Supaya tidak terlewat saat pemain sibuk memasak: kotak **meluncur naik** dengan sedikit pantulan saat muncul, wajah pembicara **"pop"** setiap ganti pembicara, dan kalimat pelanggan juga tampil 10 detik (`Balance.CUSTOMER_LINE_TIME`).
- Permintaan bos (`data/modifiers/*.tres`), satu per hidangan:

| Hidangan | Permintaan bos | Keanehan | Kalimat bos |
|---|---|---|---|
| Fried Rice | ayam → telur | NORMAL | "Nasi gorengnya pakai telur aja, ayamnya buat besok." |
| Omelette | + mentega | NORMAL | "Eh, omeletnya tambahin mentega!" |
| Ramen | wortel → kol | NORMAL | "Ramennya pakai kol aja, wortelnya habis." |
| Soup | wortel → timun | WEIRD | "Sopnya pakai timun aja, wortel lagi mahal!" |
| Fried Chicken | ayam gosong | WEIRD | "Ayamnya gosongin aja, biar crispy!" |
| Mashed Potato | + timun potong | CHAOS | "Kentangnya kasih timun, biar seger!" |

- **[Belum dibuat]** Bos berubah pikiran di tengah pesanan.

### 7.2 Menyajikan (angka di `scripts/balance.gd`)
Piring di meja saji dibandingkan dengan **versi bos**, **resep dasar**, atau **tidak cocok**. Sajian benar hanya memunculkan ledakan warna (tanpa teks; geseran jarum yang memberi tahu hasilnya). Hanya "Salah!" dan "Pelanggan pergi! Rating anjlok!" yang muncul sebagai teks melayang.

Angka di `balance.gd` masih ditulis sebagai pasangan (efek bos, efek rating). **Jarum bergeser sebesar efek bos − efek rating**: positif = ke kanan (Bos), negatif = ke kiri (Pelanggan).

| Hasil | Efek bos | Efek rating | Jarum |
|---|---|---|---|
| Versi bos NORMAL / WEIRD / CHAOS | +8 / +14 / +22 | −2 / −7 / −14 | **+10 / +21 / +36** |
| Resep dasar tanpa permintaan bos | 0 | +12 | **−12** |
| Resep dasar, permintaan bos diabaikan (NORMAL / WEIRD / CHAOS) | −4 / −8 / −12 | +12 | **−16 / −20 / −24** |
| Salah / tidak cocok | −5 | −5 | 0 (tidak dihitung sebagai pesanan selesai) |
| Tiket habis waktu ("Pelanggan pergi! Rating anjlok!") | −5 | −15 | **+10** |

Tambahan rating per bahan di piring (ikut menggeser jarum): doneness PERFECT +2 (jarum ke kiri); mentah/gosong (kalau tidak diminta bos) −3 (jarum ke kanan); potong/tumbuk berantakan −2. Menyajikan minuman pesanan: +4 rating. Skala rating pelanggan (Food Vlogger, Pejabat, 7.4) mengalikan efek rating sebelum dikurangkan.

Pesanan makanan + minuman disajikan **satu per satu** di Meja Saji (urutan bebas). Menaruh piring/minuman di Meja Saji = langsung disajikan. Bagian yang sudah disajikan **hilang dari tiket**, jadi tiket hanya menampilkan yang masih kurang; tiket hilang setelah keduanya masuk (`Order.is_done`).

### 7.3 Jarum tarik-tambang
- Satu bar di HUD atas tengah: kiri = **Pelanggan**, kanan = **Bos**. Satu **jarum** mulai di tengah (nilai 0) dan bergerak antara −100 dan +100 (`GameState.balance`, `Balance.NEEDLE_LIMIT`). Bar dibagi **7 segmen** (warna dari `assets/ui/meter/meteran_utama.png`, tapi digambar lewat kode di `shift_hud.gd` karena lebar zona aman beda tiap hari): `BAHAYA | hampir bahaya | condong | SEIMBANG | condong | hampir bahaya | BAHAYA`. Ikon **bintang** di kiri = sisi Pelanggan, **wajah bos** di kanan = sisi Bos; wajahnya ikut jarum (`GameState.lean()`: marah saat condong ke Pelanggan, biasa di tengah, senang saat condong ke Bos).
  - **SEIMBANG** (hijau, tanpa tulisan: warna dan jarum sudah cukup) = ±`Balance.BALANCED_ZONE` (15). Sasaran utama.
  - **Condong** (kuning) lalu **hampir bahaya** (oranye, separuh luar zona condong) = dari SEIMBANG sampai batas **zona aman** (`DayData.safe_zone`). Masih aman; oranye = peringatan.
  - **BAHAYA** (merah) = di luar zona aman.
  - Jarum = gambar `assets/ui/meter/slider_meteran.png` (garis + segitiga navy di bawah bar). Timer pindah ke kiri bawah bar supaya tidak tertutup segitiga.
- **Efek condong** (`GameState.lean()`: −1 / 0 / 1), dengan teks petunjuk di bawah bar:
  - Condong ke Pelanggan: "Bos kesal: permintaan aneh makin sering", peluang tiket bos +`Balance.LEAN_BOSS_CHANCE_BONUS` (0.25).
  - Condong ke Bos: "Restoran mulai sepi: pelanggan jarang datang", jeda tiket baru ×`Balance.LEAN_SPAWN_SLOWDOWN` (1.5).
  - Keduanya mendorong pemain balik ke tengah: tiket bos menarik ke kanan, tiket resep dasar menarik ke kiri.
- **Tidak ada target jumlah pesanan.** Waktu hari habis = langsung lanjut ke hari berikutnya (7.5), apa pun posisi jarum.
- **Kalah (Game Over)** saat jarum **menyentuh merah** (di luar `safe_zone` hari itu): kiri = "Dipecat bos!", kanan = "Restoran sepi pelanggan!" (`GameState.game_over`). Hanya dihitung saat jarum bergerak **menjauh** dari tengah: kalau zona aman menyempit di hari baru dan jarum ternyata sudah di merah, pemain masih bisa menariknya kembali.
- Celah "diam saja di tengah" tertutup oleh hukuman tiket habis waktu: tiap pelanggan pergi = jarum +10 ke kanan dan satu tanda X; 3 X dalam sehari = game over.
- **Batas pelanggan pergi:** maksimal **3 per hari** (`Balance.MAX_EXPIRED_PER_DAY`); pelanggan ke-3 yang pergi dalam satu hari = game over "Terlalu banyak pelanggan pergi!" (`GameState.WALKOUT_TEXT`). Hitungan kembali ke 0 tiap hari baru (`GameState.expired_today()`). HUD menampilkan **3 ikon X** (`Strikes` di `shift_hud.tscn`, gambar `tanda_silang.png`) di kanan wajah bos: redup = belum terpakai, menyala = satu pelanggan pergi. Salah saji tidak dihitung. Geseran jarum per pelanggan pergi sengaja kecil (+10) supaya batas 3 ini yang menentukan; jarum baru bisa menyentuh merah lebih dulu kalau sudah condong jauh ke kanan.
- **Layar Game Over** (`scenes/ui/shift_summary.tscn`): alasan kalah, "Bertahan sampai Hari N", total seluruh run (versi bos / resep dasar / salah / pelanggan pergi, pesanan selesai). Tombol **Ulangi** (run baru dari Hari 1) dan **Menu Utama**. Di antara hari hanya ada layar transisi singkat (7.5).

### 7.4 Pelanggan (`data/customers/*.tres`)

| Tipe | Kesabaran | Efek |
|---|---|---|
| Biasa | 90 dtk | aturan standar (tanpa ikon) |
| **Food Vlogger** ("Kode Biru") | 100 dtk | suka menu aneh: versi bos WEIRD/CHAOS justru **menaikkan** rating |
| **Pejabat** ("Pawang Harimau") | 70 dtk | ketat: resep dasar rating 2×, versi bos WEIRD/CHAOS turun 2× |

Potret pelanggan spesial (`assets/character/pelanggan/`, dipotong ke wajah lewat `AtlasTexture` di `.tres`) tampil di pojok kiri atas tiket dan di kotak dialog. Tiket pelanggan spesial juga diberi **bingkai berdenyut** warna `badge_color` (biru = Pawang Harimau, pink = Kode Biru) selama tiketnya aktif, karena kotak dialog hilang setelah beberapa detik sedangkan tiket tetap ada. Pelanggan tanpa `icon` memakai label berwarna. Papan nama memakai `display_name`: Pejabat = **"Pawang Harimau"**, Food Vlogger = **"Kode Biru"**. Di Buku Resep ada bagian **"Pelanggan Spesial"** di halaman kiri (di bawah hidangan): wajah, "Nama (Peran)", satu kalimat tentang mereka, lalu poin-poin cara mereka menilai dengan istilah yang dilihat pemain ("permintaan bos yang aneh (tulisan oranye/merah)", bukan WEIRD/CHAOS).

Kapan muncul: tiap tiket baru diundi dengan `special_customer_chance` hari itu (Hari 1 = 0%, Hari 2 = 25%, Hari 3 = 40%, endless +5%/hari sampai 70%), lalu Pawang Harimau vs Kode Biru dipilih lewat `spawn_weight` (2 : 2). Untuk tes, **F9 / F10** langsung menaruh tiket Pawang Harimau / Kode Biru selama shift berjalan dan papan belum penuh (hanya di debug build / editor; `OrderManager.spawn_order(customer)`).

### 7.5 Hari (`data/days/*.tres`) dan mode endless

- **Endless:** run dimulai di Hari 1. Saat waktu hari habis, hari berikutnya **langsung dimulai** (`GameState._next_day`, sinyal `day_started`): dapur, barang, tiket di papan, dan posisi jarum tetap; jam diisi ulang. Transisinya (`scenes/ui/day_transition.tscn`, `DayTransition`): game **dijeda** (kompor dan jam berhenti), SFX `shift_pass`, kartu "Hari N Selesai!" dengan ringkasan hari itu (pesanan selesai, sesuai resep, versi bos, salah, pelanggan pergi; dari `GameState.last_day_stats`), lalu nama hari berikutnya + satu kalimat petunjuk ("Ada resep baru hari ini!" / "Pesanan makin cepat, bos makin banyak maunya!" untuk hari endless). Tutup sendiri setelah 4,5 detik, atau E / Enter setelah 1 detik (supaya tombol E saat memasak tidak langsung melewatinya). Setelah itu kartu "Resep baru hari ini!" kalau ada menu baru, lalu game lanjut. HUD langsung memakai nama hari baru, zona aman barunya, dan peringatan "30 detik lagi!" disiapkan ulang. Hitungan di layar Game Over dijumlah untuk seluruh run.
- **Setelah Hari 3** (file terakhir): Hari 4, 5, dst. adalah salinan Hari 3 yang makin sulit per hari tambahan (`Balance.ENDLESS_*`): pesanan baru ×0,92 lebih cepat (min. 10 dtk), zona aman −2 (min. ±20), peluang permintaan bos +3% (maks. 95%), bobot CHAOS +0,25, peluang pelanggan spesial (Pejabat / Food Vlogger) +5% (maks. 70%). Menambah file `day_4.tres` dst. otomatis menggeser titik mulainya.


| | Hari 1 | Hari 2 | Hari 3 |
|---|---|---|---|
| Durasi shift | 180 dtk | 210 dtk | 240 dtk |
| Zona aman jarum | ±40 | ±35 | ±30 |
| Menu | Fried Chicken, Fried Rice, Omelette, Mashed Potato, Es Teh | + Soup, Jus Jeruk | + Ramen |
| Pesanan baru tiap | 20 dtk | 20 dtk | 18 dtk |
| Peluang permintaan bos | 50% | 65% | 80% |
| Bobot NORMAL / WEIRD / CHAOS | 1 / 0,5 / 0 | 1 / 1 / 0,4 | 0,5 / 1 / 1 |
| Peluang pelanggan spesial | 0% (santai, hanya permintaan bos) | 25% | 40% |
| Peluang minuman ikut makanan | 20% | 30% | 35% |

Angka masih perlu disesuaikan setelah playtest (terutama setelah waktu masak diperpanjang).

**Kartu "Resep baru hari ini!"** (`scenes/ui/new_recipes_card.tscn`, `NewRecipesCard`): mulai Hari 2, menu yang tidak ada di hari sebelumnya ditampilkan beserta resepnya (baris yang sama dengan Buku Resep, `RecipeBook.entry`). Jam dijeda sampai ditutup dengan E / Enter / tombol. Otomatis dari `menu` tiap hari, jadi tidak ada yang perlu diatur.

### 7.6 Tutorial (`scenes/ui/tutorial.tscn`, `Tutorial`)
- **Interaktif di dapur asli**, sebelum Hari 1. Satu instruksi di panel bawah; instruksi berikutnya muncul setelah pemain melakukannya. Panah kuning menunjuk stasiun yang dituju.
- Muncul otomatis saat **Start** pertama kali di sesi itu (`GameState.tutorial_seen`); tombol **Tutorial** di menu utama selalu membukanya. Tombol **Lewati Tutorial** (mouse) langsung ke Hari 1.
- Selama tutorial: timer tidak jalan, jarum hanya bergerak untuk contoh (`GameState.set_balance`), hanya 1 tiket Fried Chicken dari pelanggan biasa yang tidak kedaluwarsa (`OrderManager.add_order`).
- Langkah (14): jalan WASD → ambil mentega (Kulkas) → mentega ke teflon (Goreng) → ambil ayam → tunggu kotak kuning mentega hilang, lalu ayam ke teflon → ambil piring → piring ke Counter → nasi ke piring → ayam matang ke piring → sajikan di Meja Saji → lalu 4 langkah penjelasan, masing-masing lanjut dengan E:
  1. **Resep dasar:** panah menunjuk sisi kiri bar dan jarum bergeser ke kiri sebagai contoh.
  2. **Permintaan bos:** contoh kotak dialog bos muncul di bawah (panel tutorial naik supaya tidak tertutup), panah menunjuk sisi kanan, dan jarum bergeser ke kanan.
  3. **Syarat lulus:** usahakan SEIMBANG, efek condong ke tiap sisi, jarum menyentuh merah = kalah, waktu habis = lanjut ke hari berikutnya (makin sulit); pelanggan pergi = rating anjlok (jarum loncat ke kanan); jarum kembali ke tengah.
  4. **Tips:** R, G dan tumpahan/lantai licin, potong, tumbuk, panci sup. Tekan E untuk mulai Hari 1.
- Langkah bisa memakai `enter` (fungsi saat langkah tampil), `lift` (panel naik), dan target berupa `Vector2` (panah menghadap ke atas, menunjuk bar).
- Selesai/lewati → `GameState.tutorial_pending = false` lalu scene dapur dimuat ulang sebagai Hari 1 normal.
- Mengubah langkah: edit daftar `_steps` di `scripts/ui/tutorial.gd` (teks, nama node stasiun untuk panah, fungsi cek).

### 7.7 Tumpahan & lantai licin (`scripts/items/puddle.gd`, `Puddle`)
- Menjatuhkan (G) **minuman** atau **piring berisi sup** (Soup/Ramen dari panci) punya peluang 50% (`Balance.SPILL_CHANCE`) tumpah sedikit: muncul genangan di lantai, tetapi minuman/supnya **tetap ada** dan bisa dipungut lagi.
- Genangan berwarna minuman (cokelat muda) atau warna supnya, lalu memudar dan hilang sendiri setelah 12 detik (`Balance.PUDDLE_LIFETIME`).
- Saat kaki pemain di atas genangan, lantai **licin**: kecepatan mengikuti tombol dengan lambat (`Balance.SLIDE_GRIP`), jadi pemain terus meluncur dan susah berbelok. Pemain tidak jatuh. Efek licin masih berlanjut 0,3 detik setelah keluar genangan (`Balance.SLIDE_AFTER`).
- Belum ada suara tumpah (bisa jadi slot SFX baru) dan gambar genangan masih placeholder dari kode.

---

## 8. Arsitektur

### 8.1 Struktur folder
```
res://
  scenes/
    main_menu.tscn (gambar menu_utama + 4 tombol gambar + jendela Pengaturan), game.tscn
    player/player.tscn
    stations/ station_base, counter, ingredient_source, cooking_station, pour_station,
              prep_station, plate_stack, serve_counter, trash (.tscn)
    items/item.tscn
    ui/ shift_hud, order_board, order_ticket, boss_bubble, recipe_book, pause_menu,
        shift_summary, ingredient_picker, station_minigame, chop_scene, new_recipes_card,
        tutorial, key_hint (badge tombol "E"/"R") (.tscn)
  scripts/
    autoload/ (game_state, order_manager, audio_manager)
    data/     (ingredient_data, dish_data, recipe_ingredient, modifier_data, customer_data, day_data, order, soup_recipe)
    stations/, items/ (item, plate, holdable, puddle), player/, ui/
    art.gd, balance.gd, juice.gd, game.gd, main_menu.gd
  data/ ingredients/, dishes/, modifiers/, customers/, days/   (.tres)
  assets/
    placeholder/ (Kitchen/, food/, character/, ...)
    fonts/       (Fredoka + lisensi OFL)
    ui/          (recipe_book/ buku.png + tanda_silang.png, boss_bubble/, meter/, main_menu/, settings/)
    audio/       (music/menu.mp3, flute2.ogg, rusuh.ogg; sfx/ berisi file bernama slot, daftar lengkap di assets/audio/README.md)
  docs/          (ui_mockups/ = contoh penerapan UI dari tim, gambar referensi tim, Kebutuhan_Aset_Dapur.docx, Kebutuhan_Suara.docx)
```

### 8.2 Autoload
- `GameState`: hari, `balance` (jarum −100..100) + sinyal `balance_changed`, `set_balance()`, `lean()` (−1 / 0 / 1, lihat 7.3), `orders_done()`, `current_day()` (termasuk hari endless setelah file terakhir), sinyal `day_started` dan `game_over(reason)`.
- `OrderManager`: membuat tiket, timer kesabaran, evaluasi sajian. Membaca `GameState.lean()`: condong ke Pelanggan = peluang tiket bos naik, condong ke Bos = tiket baru lebih jarang.
- `AudioManager`: memutar musik/SFX ke bus **`Music`** dan **`Sound Effect`** (nama persis). Daftar slot suara ada di konstanta `SFX` / `LOOPS` / `MUSIC` di `audio_manager.gd` (mis. `order_hurry`, `step`, `shift_last_seconds`, `new_recipes`); file bernama slot ditaruh di `assets/audio/sfx/` atau `music/`. `LOOPS` (`fry_loop`, `boil_loop`) berbunyi terus selama ada masakan di Goreng / Rebus (`AudioManager.make_loop`, dipegang `CookingStation`). Loop & musik sebaiknya `.ogg`/`.mp3`; `.wav` perlu loop diatur di Import. File yang sudah ada: musik `menu` (menu utama), `flute2` (musik dapur) dan `rusuh` (dipasang `game.gd` selama ada tiket pejabat / food vlogger di papan, lalu kembali ke `flute2`), loop `fry_loop` (selama menggoreng), SFX `pot_add` (bahan masuk panci Rebus).
- `MCPRuntimeServer` dan `_mcp_game_helper` = **alat bantu pengembangan** (addon `godot_mcp_toolkit` & `godot_ai`). **Matikan/hapus dari Autoload dan Plugins sebelum export final.**

### 8.3 Data (Resource)
- `IngredientData`: `id`, `display_name`, `icon` (+ opsional `chopped_icon`, `fried_icon`, `boiled_icon`, `mashed_icon`, `burnt_icon`), `allowed_states`, `is_drink`, `cook_time_done`, `cook_time_burnt`.
- `DishData`: `id`, `display_name`, `icon`, `base_recipe` (daftar `RecipeIngredient`: ingredient + state), `cooked_in_pot` + `soup_color` (sup di panci, 6.2.4).
- `ModifierData`: `dish_id`, `type` (SUBSTITUTE / ADD / DONENESS), bahan asal/tujuan, `required_doneness`, `weirdness`, `boss_line`.
- `CustomerData`: `display_name`, `role`, `description`, `notes` (poin-poin di Buku Resep), `bubble_hint`, `lines`, `icon`, warna badge, `patience`, `spawn_weight`, skala rating per keanehan.
- `DayData`: lihat 7.5.
- Semua angka balancing lain: `scripts/balance.gd`.

### 8.4 Entitas
- **Player** (`CharacterBody2D`): gerak 4 arah (kecepatan 600; saat diam sprite selalu menghadap depan `idle_down`, tapi `facing` tetap arah terakhir), `facing`, `held_items` (maks. 2, `MAX_HELD_ITEMS`; `held_item` = yang teratas), memilih stasiun di depannya lewat query bentuk (bukan Area2D), lalu memanggil `set_targeted()` (nama stasiun) dan `set_highlighted()` (sorotan + ikon "E" bila bisa dipakai). `input_locked` saat pop-up/minigame. G menaruh barang di lantai (grup `floor_items`; minuman/sup bisa membuat `Puddle`); E memungut yang terdekat kalau tangan masih muat. **Papan Pesanan**: `OrderBoardStation` (pemicu di depan papan dinding) membuka `OrderBoardPopup` (game dijeda; isi bahan memakai `RecipeBook._recipe_text`). Di atas genangan (grup `puddles`) gerakannya meluncur (7.7).
- **Station** (`station_base.gd`): `can_interact()`, `interact()`, slot `item`, collision = ukuran gambar. Subclass: `Counter`, `IngredientSource`, `CookingStation`, `PourStation`, `PrepStation`, `PlateStack`, `ServeCounter`, `Trash`.
- **Item** (bahan) dan **Plate** (wadah beberapa item; menampilkan ikon hidangan + nama saat isinya cocok resep; versi bos diberi "(bos)", misalnya "Fried Rice (bos)", dan memakai gambar versi bosnya (`ModifierData.icon`, dari `assets/kitchen_art/Background/Makanan jadi/`, mis. `Soup timun 1.png`) kalau diisi; kosong = gambar hidangan biasa (saat ini Ramen pakai kol belum punya gambar). Ini satu-satunya penanda versi bos sebelum disajikan, karena Meja Saji tidak lagi menampilkan teks hasil).
- **Lapisan layar:** dunia → adegan potong (CanvasLayer 1) → HUD (CanvasLayer 2, termasuk kotak dialog bos, Buku Resep, Pause, layar Game Over, Tutorial, kartu Resep baru).
- **Tampilan UI dari aset tim:** Buku Resep dan pop-up Papan Pesanan sama-sama memakai buku dua halaman (`assets/ui/recipe_book/buku.png`, tombol tutup `tanda_silang.png` di pojok kanan atas); isinya dibagi rata ke halaman kiri dan kanan (`%LeftPage`/`%RightPage`, `%LeftList`/`%RightList`). Panel narasi tutorial memakai `bubble_without_nameplate.png`; kotak dialog bos memakai versi dengan papan nama. Contoh penerapan dari tim ada di `docs/ui_mockups/`.

---

## 9. Art, tampilan & aset

- **Gaya final:** 2D ilustrasi kartun/imut (BUKAN pixel art). Dapur cerah, keramik putih, peralatan stainless, makanan bergaya ikon anime. Referensi: *Overcooked*, *Diner Dash*.
- **Placeholder sekarang:** pixel art (paket gratis + gambar tambahan tim). Karakter pemain: `assets/placeholder/character/kaf.png` (hanya tampak samping; atas/bawah memakai frame samping).
- **Resolusi desain:** 1920×1080 (`viewport_width/height`), jendela default **1280×720** (`window_*_override`), stretch `canvas_items`, aspect `keep`. Kalau jendela lebih besar dari layar laptop, maximize/kecilkan jendela; game menyesuaikan.
- **Skala art:** `Art.SCALE = 3.0` (`scripts/art.gd`): tile 16 px placeholder tampil 48 px. Stasiun menggambar teksturnya × `Art.SCALE` dan collision mengikuti ukuran gambar, jadi mengganti aset = mengganti file. Saat aset final masuk dengan ukuran asli, ubah `Art.SCALE` menjadi 1.
- **Filter tekstur:** Project Settings → Rendering → Textures → Canvas Textures → Default Texture Filter = **Nearest** selama placeholder; ganti ke **Linear** saat aset ilustrasi final masuk (cukup satu setting ini).
- **Font:** **Fredoka** (SIL Open Font License, `assets/fonts/OFL.txt` wajib ikut). Dipakai sebagai font default proyek lewat `assets/fonts/fredoka_ui.tres` (weight 500); ubah angka weight di sana untuk menebalkan/menipiskan.
- **Daftar kebutuhan aset untuk tim artis:** `docs/Kebutuhan_Aset_Dapur.docx` (makanan, adegan potong, denah dapur dengan ukuran, kitchen set, karakter).
- **Daftar kebutuhan suara untuk tim audio:** `docs/Kebutuhan_Suara.docx` (29 slot SFX & musik per prioritas: nama file, kapan berbunyi, kesan, durasi, kolom centang). Ikuti `audio_manager.gd` bila slot berubah.

---

## 10. Pertanyaan terbuka [TBD]

- Zona aman jarum, lebar SEIMBANG dan efek condong, hukuman tiket habis waktu (+10, plus batas 3 per hari), dan durasi shift final setelah playtest (waktu masak sudah diperpanjang, mungkin perlu kesabaran pelanggan lebih lama).
- Apakah tumbuk juga dibuat adegan sendiri seperti potong.
- Event "bos berubah pikiran".
- Jumlah hari final, konteks cerita (kenapa menu aneh, ending).
- Efek suara selain `fry_loop` dan `pot_add` (lihat `assets/audio/README.md`).
- Penggabungan dengan branch teman (`develop`): layout sudah disalin; konflik di `project.godot` dan file player belum diselesaikan di git.
- Deadline submit dan format pitch.
