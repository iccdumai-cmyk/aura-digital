# AURA DIGITAL — MVP awal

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

Modul desain grafis menyusun prompt untuk digunakan di ChatGPT, tidak membuat gambar langsung. PDF massal, sertifikat, dan ID Card dibuat melalui dialog cetak browser dan tidak disimpan di database. Untuk menambahkan tabel silsilah, wedding/RSVP, QR, dan Super Admin, jalankan ulang schema terbaru. Google Drive memerlukan konfigurasi OAuth dari pemilik project Google Cloud.

## Menyiapkan Supabase

1. Buka **Supabase Dashboard → SQL Editor** pada project AURA DIGITAL.
2. Salin dan jalankan seluruh isi [`schema.sql`](./schema.sql).
3. Pastikan **Authentication → Providers → Email** aktif.
4. Atur **Authentication → URL Configuration → Site URL** ke alamat Netlify. Tambahkan alamat pratinjau Netlify ke Redirect URLs bila digunakan.
5. Aplikasi sudah memakai Project URL dan publishable key yang telah tersedia. Jika perlu mengganti kunci, buka ikon pengaturan koneksi setelah aplikasi dimuat.
6. Jangan memasukkan `service_role` key ke halaman web. Aplikasi browser hanya memakai publishable key dan mengandalkan RLS.

## Google Drive pribadi

1. Di Google Cloud Console, aktifkan **Google Drive API** dan buat **OAuth Client ID** untuk aplikasi web.
2. Tambahkan origin `https://kaleidoscopic-dodol-a65738.netlify.app` sebagai Authorized JavaScript origin pada OAuth client.
3. Masuk AURA DIGITAL → ikon pengaturan, masukkan OAuth Client ID, tekan **Simpan Client ID**, lalu **Hubungkan Google Drive**.
4. Buka dokumen yang ingin disimpan dan pilih **Simpan TXT ke Drive**. Aplikasi hanya meminta scope `drive.file`; token akses berada di memori sesi browser.
5. Jika domain resmi `aura.hifai.pro` mulai dipakai, tambahkan domain tersebut sebagai origin OAuth juga.

## Mengaktifkan Super Admin

Setelah akun admin mendaftar dan masuk setidaknya sekali, buka SQL Editor dan jalankan perintah berikut dengan mengganti email:

```sql
insert into public.platform_admins(user_id)
select id from auth.users where email = 'EMAIL_ADMIN_ANDA'
on conflict (user_id) do nothing;
```

Panel admin memeriksa peran di database; akun tidak dapat memberikan hak admin kepada dirinya sendiri dari browser.

## Menjalankan secara lokal

Jalankan server web statis dari folder ini, misalnya:

```sh
python3 -m http.server 4173
```

Buka `http://localhost:4173`. Koneksi Supabase memerlukan akses internet di browser.

## Netlify

Publikasikan folder ini sebagai situs statis atau hubungkan folder/repository ke Netlify. Tidak ada build command; publish directory adalah folder proyek ini. File `netlify.toml` mengarahkan URL aplikasi ke `index.html`.

## Keamanan dan batas MVP


## Development Test — 10 Desember 2026
Pengujian deployment otomatis GitHub dan Netlify.
- Data hanya dapat diakses setelah login; RLS menjadi pagar utama di database.
- Setiap dokumen dan anggota memiliki pemilik `user_id`. Akses organisasi memakai keanggotaan database.
- Kunci publishable bukan kunci rahasia, tetapi tetap jangan menaruh `service_role` atau kredensial OAuth di kode browser.
- Sebelum penggunaan komersial, lengkapi kebijakan privasi, penghapusan akun/data, verifikasi email, prosedur pemulihan akun, audit RLS, dan uji registrasi/login serta akses antar-akun.
- Integrasi Drive harus memakai alur OAuth dengan token yang dijaga; fitur itu belum aktif pada MVP ini.
