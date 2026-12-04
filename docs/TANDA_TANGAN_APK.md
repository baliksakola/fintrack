# Tanda tangan APK tetap

Dikerjakan sekali saja. Android hanya mau menimpa aplikasi lama jika APK baru
ditandatangani dengan kunci yang sama.

**Jangan pernah** mengunggah file kunci atau kata sandinya ke repo (repo ini
publik), dan jangan mengirimkannya lewat chat.

## 1. Buat kunci (di komputer)

Perlu `keytool`, yang tersedia di JDK atau Android Studio
(Windows: `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`).

    keytool -genkeypair -v -keystore fintrack.jks -storetype PKCS12 -alias fintrack -keyalg RSA -keysize 2048 -validity 10000

Isi kata sandi (minimal 6 karakter). Pertanyaan nama dan kota boleh diisi bebas.

## 2. Ubah kunci menjadi teks

Windows (PowerShell), hasilnya langsung tersalin ke clipboard:

    [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\fintrack.jks")) | Set-Clipboard

Linux:

    base64 -w0 fintrack.jks

macOS:

    base64 -i fintrack.jks | pbcopy

## 3. Simpan di GitHub

Buka repo, lalu **Settings → Secrets and variables → Actions → New repository secret**.

| Nama | Isi |
|---|---|
| `KEYSTORE_BASE64` | teks hasil langkah 2 |
| `KEYSTORE_PASSWORD` | kata sandi dari langkah 1 |

## 4. Simpan cadangan

Simpan `fintrack.jks` dan kata sandinya di dua tempat aman. Jika hilang, aplikasi
harus di-uninstall dulu sebelum memasang APK dengan kunci baru.

## 5. Pasang APK pertama yang bertanda tangan tetap

1. Di aplikasi, buka **Lainnya → Buat backup**. Pastikan filenya tersimpan di luar
   folder aplikasi dan kata sandinya Anda ingat.
2. Jalankan build: **Actions → FinTrack Android CI → Run workflow** (branch `main`).
3. Unduh artifact bernama `fintrack-apk`. Jika namanya
   `fintrack-apk-tanpa-kunci-tetap`, secret belum terbaca; jangan lanjutkan.
4. Uninstall aplikasi lama, pasang APK baru, lalu **Pulihkan backup**.

Setelah ini, APK berikutnya cukup ditimpa. PIN dan pengaturan biometrik perlu
diatur ulang setelah uninstall.
