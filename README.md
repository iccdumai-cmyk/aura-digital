# AURA DIGITAL PRO V2 — Secure & Optimized Edition

Status: baseline penguatan V2 dan audit V9-B sudah tersimpan pada branch `development`. Preview Netlify berhasil dimuat; pengujian fungsional, akses antar-akun, dan audit keamanan nyata masih harus diselesaikan sebelum rilis production.

Aplikasi web statis berbahasa Indonesia untuk mulai mengelola administrasi dan data organisasi. Dibuat tanpa proses build agar dapat dipublikasikan sebagai situs statis di Netlify.

## Yang sudah bisa digunakan

- Daftar dan masuk menggunakan Supabase Auth.
- Menyimpan draf administrasi satuan ke tabel `documents`.
- Membuat draf proposal, SOP, notulen, rencana kerja, laporan, dan berita acara dari kerangka siap isi.
- Menambah, mencari, dan menghapus data anggota pada tabel `members`.
- Membuat ruang organisasi dan memilih ruang aktif.
- Membuat dokumen massal dari daftar nama dan template di browser.
- Mengunduh arsip TXT atau mencetak kumpulan dokumen menjadi PDF melalui browser.
- Menyiapkan sertifikat A4 lanskap atau ID Card dari daftar penerima, lalu mencetaknya melalui browser.
- Menyimpan data silsilah privat per akun.
- Membuat undangan wedding yang dapat dibagikan dengan halaman publik dan formulir RSVP.
- Menerbitkan kode verifikasi sertifikat dengan QR browser dan pemeriksaan publik.
- Menyusun undangan VIP personal, menyimpan draf, dan mencetaknya.
- Menghubungkan Google Drive pribadi pengguna untuk menyimpan draf teks.
- Menyalin prompt ke clipboard dan membuka ChatGPT.
- Menyusun prompt desain grafis dari jenis media, ukuran, audiens, gaya visual, warna, dan informasi acara; brief dapat disimpan sebagai draf.
- Menyiapkan naskah undangan wedding dari data yang diisi.
- Dashboard responsif untuk desktop dan ponsel.
- RLS dasar untuk profil, dokumen, anggota, dan ruang organisasi.

Modul desain grafis menyusun prompt untuk digunakan di ChatGPT, tidak membuat gambar langsung. PDF massal, sertifikat, dan ID Card dibuat melalui dialog cetak browser dan tidak disimpan di database. Modul silsilah, wedding/RSVP, QR, dan Super Admin bergantung pada tabel serta policy Supabase yang sudah ada. Perubahan skema harus dibuat sebagai migrasi yang ditinjau dan dicadangkan; jangan menjalankan ulang skema penuh pada database produksi. Google Drive memerlukan konfigurasi OAuth dari pemilik project Google Cloud.

## Menyiapkan Supabase

1. Pastikan project yang dipilih bernama **aura digital pro** dan periksa branch sebelum mengubah pengaturan.
2. Jangan jalankan ulang seluruh [`schema.sql`](./schema.sql) pada project produksi. Perubahan database harus diaudit, dicadangkan, disetujui, lalu dijalankan sebagai migrasi terpisah.
3. Pastikan **Authentication → Providers → Email** aktif.
4. Atur **Authentication → URL Configuration** sesuai domain yang dipakai. Alamat development dan production Netlify tercantum di bagian Netlify.
5. Aplikasi memakai Project URL dan publishable key. Jika perlu mengganti koneksi, gunakan pengaturan aplikasi. Jangan memasukkan `service_role` key atau secret key ke halaman web.
6. Branch Development saat ini diarahkan ke project database berlabel **PRODUCTION**. Hindari pengujian yang menulis data sampai tersedia prosedur uji yang aman.
7. Pemeriksaan dashboard pada 10 Desember 2026 menunjukkan belum ada backup; paket Free tidak menyediakan project backups. Migrasi database ditahan sampai backup lengkap dan uji pemulihannya tersedia pada lingkungan uji terisolasi.


## Google Drive pribadi

1. Di Google Cloud Console, aktifkan **Google Drive API** dan buat **OAuth Client ID** untuk aplikasi web.
2. Tambahkan `https://development--sparkly-souffle-4b51bf.netlify.app` dan `https://sparkly-souffle-4b51bf.netlify.app` sebagai Authorized JavaScript origins pada OAuth client.
3. Masuk AURA DIGITAL → ikon pengaturan, masukkan OAuth Client ID, tekan **Simpan Client ID**, lalu **Hubungkan Google Drive**.
4. Buka dokumen yang ingin disimpan dan pilih **Simpan TXT ke Drive**. Aplikasi hanya meminta scope `drive.file`; token akses berada di memori sesi browser.
5. Jika domain resmi `aura.hifai.pro` mulai dipakai, tambahkan domain tersebut sebagai origin OAuth juga.

## Mengaktifkan Super Admin

Identitas Super Admin belum ditetapkan. Jangan menjalankan SQL untuk memberi hak administrator sebelum identitasnya dikonfirmasi, hasil audit database ditinjau, dan perubahan disetujui. Panel admin memeriksa peran di database; akun tidak dapat memberikan hak admin kepada dirinya sendiri dari browser.

## Menjalankan secara lokal

Jalankan server web statis dari folder ini, misalnya:

```sh
python3 -m http.server 4173
```

Buka `http://localhost:4173`. Koneksi Supabase memerlukan akses internet di browser.

## Netlify

- Development: `https://development--sparkly-souffle-4b51bf.netlify.app/`
- Production: `https://sparkly-souffle-4b51bf.netlify.app/`

Repository terhubung ke Netlify: perubahan pada branch `development` menghasilkan deployment pratinjau yang sudah diuji tanpa mengurangi kredit; perubahan production berasal dari branch `main`. Tidak ada build command; publish directory adalah folder proyek ini. File `netlify.toml` mengatur fallback aplikasi dan security headers dasar. Simpan kredit production untuk satu deployment setelah V2 final.

## Keamanan dan status rilis


- Source sudah ditinjau secara statis. Peninjauan ini bukan bukti bahwa sistem sudah aman; alur fungsional dan akses antar-akun belum diuji.
- Kunci publishable boleh berada di browser; jangan menaruh `service_role`, secret key, password, atau token OAuth di source code.
- Sebelum penggunaan komersial, selesaikan validasi RLS, aturan peran organisasi, penghapusan akun/data, verifikasi email, prosedur pemulihan akun, backup/recovery, dan uji fitur.
- Branch `development` memakai project Supabase berlabel **PRODUCTION**. Jangan jalankan uji yang mengubah data pada preview tanpa prosedur data uji yang aman.
- Perubahan pada branch `development` menggunakan deployment pratinjau Netlify. Perubahan production hanya melalui `main` setelah peninjauan dan persetujuan.
