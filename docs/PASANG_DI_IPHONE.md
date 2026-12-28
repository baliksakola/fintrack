# Memasang FinTrack di iPhone (gratis, lewat laptop Windows)

## Ambil file IPA
1. Buka tab **Actions** di GitHub, pilih **FinTrack iOS**.
2. Buka run yang berhasil (atau jalankan dengan **Run workflow**).
3. Unduh artifact **fintrack-ipa**, lalu ekstrak sampai mendapat `FinTrack.ipa`.

## Pasang dengan Sideloadly
1. Pasang Sideloadly (sideloadly.io) beserta iTunes dan iCloud sesuai petunjuk di situsnya.
2. Sambungkan iPhone dengan kabel, ketuk **Percayai komputer ini**.
3. Tarik `FinTrack.ipa` ke Sideloadly, isi Apple ID, klik **Start**.
4. Di iPhone: **Pengaturan > Umum > VPN & Manajemen Perangkat**, percayai Apple ID Anda.
5. iOS 16 ke atas: aktifkan **Pengaturan > Privasi & Keamanan > Mode Pengembang**.

## Perlu diingat
- Dengan Apple ID gratis, aplikasi berlaku **7 hari**. Pasang ulang dengan cara yang sama
  dan Apple ID yang sama. **Jangan hapus aplikasinya**, karena data ikut terhapus.
- Buat backup secara berkala lewat menu **Buat backup**.
- **Backup otomatis** menyimpan ke **File > Di iPhone Saya > FinTrack Paday > Backup FinTrack**.
  Folder ini ikut terhapus jika aplikasi dihapus, jadi salin sesekali ke iCloud Drive atau laptop.
- Pindah data dari Android: **Buat backup** di Android, kirim file `.ftbackup` ke iPhone,
  lalu **Pulihkan backup** dengan kata sandi yang sama.
