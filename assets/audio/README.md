# Audio

AudioManager (`scripts/autoload/audio_manager.gd`) memutar file berdasarkan **nama file**.
Taruh file di folder yang sesuai, beri nama persis seperti slot di bawah (format `.ogg`, `.wav`, atau `.mp3`).
Slot tanpa file = diam. Tidak perlu mengubah kode.

## sfx/  (bus "Sound Effect")

| File | Kapan diputar |
|---|---|
| pickup | Ambil item / piring (**ada**: pickup.mp3) |
| place | Taruh item di stasiun atau piring (**ada**: place.mp3) |
| trash | Buang ke tempat sampah |
| chop | Satu potongan (minigame potong) (**ada**: chop.ogg) |
| chop_miss | Potongan salah urutan (**ada**: chop_miss.ogg) |
| mash | Satu tekanan mash |
| prep_done | Minigame potong selesai |
| mash_done | Minigame mash selesai (**ada**: mash_done.ogg) |
| cook_start | Bahan mulai digoreng / direbus |
| pot_add | Bahan dimasukkan ke panci Rebus (**ada**: pot_add.mp3) |
| cook_warning | Hampir gosong / tumpah (**ada**: cook_warning.ogg) |
| burnt | Gosong / tumpah (**ada**: burnt.ogg) |
| pour | Mulai menuang minuman |
| order_new | Tiket pesanan baru (**ada**: order_new.ogg) |
| boss_talk | Bos memberi permintaan |
| order_hurry | Kesabaran pelanggan hampir habis |
| order_expired | Pelanggan pergi (**ada**: order_expired.ogg) |
| serve_base | Sajian sesuai resep (**ada**: serve_base.ogg) |
| serve_boss | Sajian versi bos (**ada**: serve_boss.ogg) |
| serve_drink | Minuman diantar |
| serve_wrong | Sajian salah (**ada**: serve_wrong.ogg) |
| shift_pass | Transisi ke hari berikutnya (**ada**: shift_pass.ogg) |
| shift_fail | Game over (**ada**: shift_fail.ogg) |
| ui_click | Klik tombol |
| shift_last_seconds | Waktu hari tinggal 30 detik (**ada**: shift_last_seconds.mp3) |
| new_recipes | Kartu "Resep baru hari ini!" muncul |
| step | Langkah kaki pemain |

Suara berulang (diputar terus selama memasak, folder sfx/ juga):

| File | Kapan diputar |
|---|---|
| fry_loop | Desis selama ada makanan di teflon (**ada**: fry_loop.mp3) |
| boil_loop | Air mendidih selama ada bahan di panci |

## music/  (bus "Music", diulang otomatis)

| File | Kapan diputar |
|---|---|
| menu | Main menu (**ada**: menu.mp3) |
| flute2 | Selama shift di dapur (**ada**: flute2.ogg) |
| rusuh | Di dapur selama ada tiket pelanggan spesial (pejabat / food vlogger) (**ada**: rusuh.ogg) |

Pakai `.ogg` atau `.mp3` untuk musik. File `.wav` hanya berulang kalau "Loop Mode" diatur di Import dock.
Menambah slot baru: tambahkan namanya di `SFX` / `MUSIC` di audio_manager.gd, lalu panggil `AudioManager.play_sfx(&"nama")`.
