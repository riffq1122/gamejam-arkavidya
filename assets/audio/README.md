# Audio

AudioManager (`scripts/autoload/audio_manager.gd`) memutar file berdasarkan **nama file**.
Taruh file di folder yang sesuai, beri nama persis seperti slot di bawah (format `.ogg`, `.wav`, atau `.mp3`).
Slot tanpa file = diam. Tidak perlu mengubah kode.

## sfx/  (bus "Sound Effect")

| File | Kapan diputar |
|---|---|
| pickup | Ambil item / piring |
| place | Taruh item di stasiun atau piring |
| trash | Buang ke tempat sampah |
| chop | Satu potongan (minigame potong) |
| chop_miss | Potongan salah urutan |
| mash | Satu tekanan mash |
| prep_done | Minigame potong / mash selesai |
| cook_start | Bahan mulai digoreng / direbus |
| cook_warning | Hampir gosong / tumpah |
| burnt | Gosong / tumpah |
| pour | Mulai menuang minuman |
| order_new | Tiket pesanan baru |
| boss_talk | Bos memberi permintaan |
| order_expired | Pelanggan pergi |
| serve_base | Sajian resep dasar |
| serve_boss | Sajian versi bos |
| serve_drink | Minuman diantar |
| serve_wrong | Sajian salah |
| shift_pass | Shift lulus |
| shift_fail | Shift gagal |
| ui_click | Klik tombol |

## music/  (bus "Music", diulang otomatis)

| File | Kapan diputar |
|---|---|
| menu | Main menu |
| kitchen | Selama shift di dapur |

Pakai `.ogg` atau `.mp3` untuk musik. File `.wav` hanya berulang kalau "Loop Mode" diatur di Import dock.
Menambah slot baru: tambahkan namanya di `SFX` / `MUSIC` di audio_manager.gd, lalu panggil `AudioManager.play_sfx(&"nama")`.
