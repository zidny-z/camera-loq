# camera-loq — Diagnosis Kamera Lenovo LOQ 15IAX9

Catatan dan skrip diagnosis untuk kamera internal Lenovo LOQ 15IAX9 (i5-13450HX, RTX 3050 6GB) yang sering crash / "not detected" setelah 21 kali reinstall Windows, update BIOS, dan update driver. Tujuannya: memastikan apakah akar masalah ada di software (driver/OS) atau hardware, lalu menentukan langkah lanjut (klaim garansi atau ganti modul). Ini bukan aplikasi — hanya dokumentasi + skrip yang dijalankan lokal.

**Status:** Selesai — kamera kembali normal di Windows (uji stream 720p@30 selama 5 menit stabil: 9014 frame, 0 drop) · **Terakhir update:** 2026-12-17 · **Deploy:** Tidak ada — bukan aplikasi, hanya dokumentasi + skrip PowerShell

## Fitur

- Lima skrip PowerShell (elevated) untuk rollback driver, reset device, rebind bersih, dan mematikan USB selective suspend.
- Dokumentasi dua tahap: temuan awal (`diagnosis.md`) dan kesimpulan akhir (`diagnosis-final.md`).
- Analisis dari 5 model AI: `sonnet.md`, `gemini.md`, `kimi.md`, `deepseek.md`, `qwen.md` (plus `prompt.md`, `plan.md`, `next-plan.md`).
- Bukti uji: `camera-test.jpg`.

## Tech stack

- Windows PowerShell (admin): `pnputil`, `Enable-PnpDevice` / `Disable-PnpDevice`, `Get-PnpDevice`, `powercfg`
- Stack kamera: Realtek `usbvideo.sys` + `WdmCompanionFilter.sys` (DMFT), sensor SunplusIT `USB\VID_174F&PID_246D`
- Uji stream dan mode table via DirectShow: `ffmpeg -f dshow -list_options true -i video="Integrated Camera"`
- Driver terkait: `oem0.inf`/`oem93.inf` (Realtek 10.0.22000.20390, DMFT "NB" dari Windows Update) dan `oem26.inf` (Realtek 10.0.22000.20327, versi lama yang sempat dipakai saat rollback)

## Menjalankan / build

Tidak ada build — ini kumpulan skrip. Semua skrip dijalankan di PowerShell **sebagai Administrator**, dari folder ini.

| Skrip | Fungsi |
|---|---|
| `reset-camera.ps1` | Restart FrameServer, disable/enable device (composite + MI_00 + MI_02) untuk memaksa sensor re-init, lalu cek mode table |
| `fix-camera-driver.ps1` | Hapus driver baru `oem0.inf` (10.0.22000.20390), rescan, restart device agar jatuh kembali ke `oem26.inf` (10.0.22000.20327) |
| `rebind-camera.ps1` | Disable device, install ulang `rtlejf.inf` (oem26) via pnputil, enable kembali, lalu verifikasi binding driver |
| `fix-usb-suspend.ps1` | Matikan USB selective suspend (AC + DC) dan verifikasi driver yang terikat |
| `enable-camera.ps1` | Re-enable device (composite, MI_00, MI_02) yang sedang disabled dan menampilkan status akhir |

Contoh:

```powershell
# PowerShell sebagai Administrator
powershell -ExecutionPolicy Bypass -File .\reset-camera.ps1
```

Catatan: skrip verifikasi memanggil `C:\ffmpeg\bin\ffmpeg.exe`; sesuaikan path kalau ffmpeg ada di lokasi lain.

## Deploy

Belum ada — bukan aplikasi yang bisa di-deploy; hanya dokumentasi dan skrip yang dijalankan lokal di mesin yang sedang didiagnosis.

## Struktur folder

```
camera-loq/
├── diagnosis.md          # Temuan awal (teori stream-contention Discord)
├── diagnosis-final.md    # Kesimpulan akhir (kegagalan di level sensor)
├── plan.md               # Rencana troubleshooting 5 fase
├── next-plan.md          # Konsensus 5 model + langkah lanjutan
├── prompt.md             # Prompt yang dipakai untuk 5 model
├── sonnet.md / gemini.md / kimi.md / deepseek.md / qwen.md   # Analisis per model
├── reset-camera.ps1 / fix-camera-driver.ps1 / rebind-camera.ps1 /
│   fix-usb-suspend.ps1 / enable-camera.ps1                    # Skrip diagnosis (admin)
├── camera-test.jpg       # Bukti uji (frame 720p)
└── .gitignore            # Abaikan .commandcode/ dan log uji
```

## Status & catatan

Kesimpulan diagnosis (dari `diagnosis-final.md`):

**Temuan sebelum perbaikan:**
- Device kamera berstatus OK (code 0) dan mode table lengkap (1280x720, 960x540, 640x480, 320x240; YUY2 + NV12).
- Stream mati ~0.1-0.5 detik setelah start dengan I/O error di semua resolusi — pada kedua versi driver dan dengan USB selective suspend dimatikan. Tidak ada error USB di event log.
- Bukan regresi driver, bukan masalah mode table, bukan power management, dan bukan aplikasi (uji dilakukan lewat DirectShow mentah dengan ffmpeg).
- Konsisten dengan kegagalan hardware: pipa isochronous UVC di modul kamera (sensor SunplusIT) — kemungkinan sensor, koneksi internal, atau kabel ribbon yang terjepit di engsel.
- Karena itu 21 kali reinstall Windows tidak menolong: masalahnya di luar partisi OS.
- Reverse-engineering aplikasi Camera ditolak oleh semua model sebagai pendekatan yang salah.
- Kondisi akhir sistem: driver `10.0.22000.20390` (oem93.inf, re-push Windows Update), semua device OK, mode table lengkap, selective suspend disabled.
- Retest 2026-12-17: stream 720p@30 stabil — 5 menit penuh (9014 frame, 30.04 fps, 0 drop) dan capture frame `camera-test.jpg` berhasil.
- Repo git ada di root folder ini; `.commandcode/` dan log uji (`streamtest.*`) di-ignore.

## Next (kalau masalah muncul lagi)

1. Jalankan `reset-camera.ps1` (elevated) lalu restart — memulihkan mode table dan membersihkan state stream sensor.
2. Pastikan USB selective suspend tetap disabled.
3. Kalau tetap drop: hard power cycle (shutdown, cabut charger, tahan tombol power ~30 detik), atau klaim garansi / ganti modul kamera (~$15-30, swap 5 sekrup) / pakai webcam USB eksternal.
