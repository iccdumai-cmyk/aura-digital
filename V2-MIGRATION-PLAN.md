# Rancangan Penguatan Database V2 — untuk ditinjau

**Project:** AURA DIGITAL PRO — Supabase `aura digital pro`

**Tanggal:** 10 Desember 2026

**Status:** rancangan saja; bukan skrip SQL; belum disetujui untuk diterapkan.

**Pembaruan gerbang backup (10 Desember 2026):** pemeriksaan hanya-baca dashboard `aura digital pro` pada branch `main` menunjukkan belum ada backup. Halaman Backups menyatakan paket Free tidak mencakup project backups; scheduled backups memerlukan upgrade ke Pro. Tidak ada upgrade, ekspor, atau perubahan database yang dilakukan. Karena backup dan uji pemulihan belum tersedia, migrasi database tetap tertahan. Jalur lanjutan yang aman: siapkan backup mandiri yang mencakup skema dan data, lalu pulihkan ke lingkungan uji terisolasi; atau pertimbangkan paket yang menyediakan backup terjadwal dan tetap lakukan uji pemulihan. Jangan lanjut ke SQL sampai satu jalur backup/restore terbukti dan disetujui.


**Batas:** tidak menyentuh project `aura-pro`, tidak mengubah data, dan tidak menjalankan SQL.

## Tujuan

Menutup temuan V9-B dengan perubahan bertahap yang menjaga data dan fitur lama, menetapkan kewenangan organisasi di database, membatasi permukaan akses publik, dan menyediakan pemulihan sebelum perubahan besar.

## Gerbang wajib sebelum eksekusi

1. Konfirmasi target project `aura digital pro`, ref project, dan branch database yang tepat pada saat pekerjaan dimulai.
2. Dapatkan backup database yang mencakup skema dan data; simpan di luar project yang akan diubah. Catat waktu, ukuran, dan cakupannya.
3. Buktikan pemulihan backup pada database uji yang terisolasi. Backup yang belum pernah dipulihkan belum memenuhi gerbang ini.
4. Buat lingkungan uji yang tidak memakai project database berlabel **PRODUCTION**. Jangan memakai `aura-pro` yang bukan project ini.
5. Ambil snapshot katalog live read-only terbaru untuk tabel, policy, grants, fungsi, constraints, dan FK sebelum menyusun migrasi final.
6. Setujui matriks kewenangan dan rencana migrasi final yang ditinjau. Baru setelah itu skrip SQL boleh dipersiapkan untuk eksekusi terkontrol.
7. Jalankan migrasi satu tahap per satu tahap, verifikasi hasil, dan hentikan jika jumlah data, policy, atau akses berbeda dari perkiraan.

**Status gerbang saat ini:** belum lulus. Backup/restore belum dibuktikan, preview masih terhubung ke database berlabel Production, matriks peran belum disahkan, dan persetujuan untuk SQL spesifik belum diberikan.

## Matriks hak yang diusulkan

`organizations.owner_id` menjadi sumber kebenaran untuk kepemilikan. Peran `owner` yang mungkin tersimpan di `organization_members` perlu diaudit dan direkonsiliasi sebelum role itu dihapus dari aturan atau data. Pemindahan kepemilikan hanya lewat prosedur atomik yang mencatat pemilik lama dan baru.

| Peran | Baca data ruang organisasi | Buat draf sendiri | Ubah/hapus konten organisasi | Kelola anggota aplikasi | Ubah peran / kepemilikan |
|---|---:|---:|---:|---:|---:|
| Owner | Ya | Ya | Ya | Ya | Ya, kecuali tindakan transfer harus memakai prosedur khusus |
| Admin | Ya | Ya | Ya | Ya, dalam batas organisasi | Tidak dapat mengangkat Owner atau mengganti Owner |
| Editor | Ya | Ya | Ya, untuk dokumen dan catatan organisasi | Tidak | Tidak |
| Member | Ya, sesuai jenis data yang disepakati | Ya, hanya draf miliknya | Tidak atas konten orang lain | Tidak | Tidak |
| Viewer | Ya, hanya baca | Tidak | Tidak | Tidak | Tidak |

Catatan rancangan:

- `members` adalah daftar orang/anggota organisasi, sedangkan `organization_members` adalah akun yang memiliki akses aplikasi. Nama yang mirip tidak boleh membuat dua model ini tercampur.
- `family_members` tetap privat per akun kecuali kelak ada fitur berbagi keluarga yang disetujui secara eksplisit.
- User non-admin tidak boleh mengubah `user_id`, `organization_id`, `owner_id`, atau status publik secara tidak sah lewat request API langsung.
- `organization_members.role` tidak boleh menjadi jalan pintas untuk memberi hak Owner. Penambahan, perubahan, dan pencabutan role perlu memvalidasi aktor serta target pada server/database.
- Kebijakan pada setiap tabel mengikuti peran di database; menyembunyikan tombol pada UI bukan kontrol akses.

## Tahap migrasi yang direncanakan

### M0 — Inventaris dan perlindungan

Hanya baca katalog live, hitung baris dan orphan, inventaris role, periksa FK cascade dan grants, lalu backup dan uji pemulihan. Tidak ada perubahan data.

### M1 — Akses organisasi

Rancang helper otorisasi berprinsip minimum dan policy terpisah per aksi. Uji matriks Owner/Admin/Editor/Member/Viewer dengan minimal dua akun di dua organisasi. Pastikan akun A tidak bisa membaca, mengubah, menghapus, atau memindahkan baris organisasi B melalui API langsung.

### M2 — RSVP dan undangan publik

Pisahkan data publik dari tabel internal: pengunjung hanya menerima kolom undangan yang memang perlu ditampilkan. Kiriman RSVP melewati batas server tepercaya yang memvalidasi invite aktif, panjang dan tipe input, serta perlindungan spam/rate. Jangan mengandalkan validasi HTML saja. Sediakan idempotensi atau aturan duplikasi yang menjaga tamu sah.

### M3 — penghapusan dan kepemilikan

Rancang arsip/soft delete untuk organisasi dan konten, prosedur retensi, serta transfer owner yang atomik. Pertahankan hard delete hanya untuk proses pemulihan/retensi yang jelas. Uji bahwa arsip dapat dipulihkan dan bahwa tidak ada cascade tak terencana.

### M4 — audit aktivitas dan profil

Catat aktor, waktu, aksi, dan objek tanpa menyalin isi dokumen atau data pribadi yang tidak diperlukan. Periksa akun tanpa profil melalui laporan read-only, lalu rancang rekonsiliasi idempoten. Jangan mengangkat Super Admin sampai identitasnya dipastikan dan disetujui.

### M5 — storage dan optimasi dokumen

Ukur Base64 dan ukuran payload sebelum migrasi. Rancang private Storage, akses signed URL berumur pendek, batas ukuran dan tipe file, serta cara kembali ke konten lama jika migrasi gagal. Migrasi harus mempertahankan tautan dan isi dokumen.

## Uji penerimaan sebelum perubahan production

- Semua role dapat melakukan hanya aksi yang diizinkan pada ruang sendiri.
- Permintaan REST langsung dan manipulasi parameter tidak melewati RLS.
- Dua organisasi terisolasi; ID organisasi atau baris yang ditebak tidak memberikan akses.
- Viewer dan Member tidak dapat mengganti role, pemilik, atau status publik.
- Undangan draft tidak dapat dibaca publik; undangan terbit menampilkan kolom minimum.
- RSVP palsu, terlalu panjang, berulang, dan spam ditolak atau dibatasi di lapisan server.
- Penghapusan organisasi/akun tidak menghilangkan data tanpa jalur pemulihan yang disepakati.
- Transfer owner menjaga akses organisasi dan menghasilkan audit log.
- Signup, verifikasi email, login, logout, pemulihan akun, dokumen, anggota, sertifikat/QR, undangan, RSVP, dan Google Drive diuji pada data uji.
- Backup berhasil dipulihkan; hasil dan waktu pemulihan dicatat.
- Aplikasi preview tidak menulis ke database produksi; biaya deployment production tetap disimpan sampai rilis final.

## Rollback dan penghentian

- Simpan versi skema dan migrasi yang digunakan beserta hash file dan waktu eksekusi.
- Untuk migrasi additive, siapkan langkah balik yang diuji sebelum pelaksanaan. Jangan menjanjikan rollback otomatis untuk perubahan yang menghapus atau mengubah data.
- Hentikan migrasi bila hasil pemeriksaan row count, role, atau policy tidak cocok dengan snapshot pra-migrasi.
- Jika verifikasi gagal, blokir uji tulis dan pulihkan backup pada proses terkontrol; jangan menjalankan ulang seluruh `schema.sql` sebagai rollback.

## Keputusan yang perlu disahkan sebelum membuat SQL final

1. Apakah matriks peran pada dokumen ini sesuai konsep produk?
2. Apakah Owner/Admin boleh menghapus data langsung, atau seluruh penghapusan harus melalui arsip/masa pemulihan?
3. Berapa lama masa retensi arsip dan audit log?
4. Apakah Member boleh membuat draf organisasi sendiri yang dapat dibaca anggota lain?
5. Apakah RSVP boleh menerima nama yang sama beberapa kali untuk satu undangan, dan batas pesan yang diinginkan?
6. Siapa identitas Super Admin? Belum ada identitas yang dimasukkan dalam rancangan ini.

Persetujuan umum untuk melanjutkan proyek tidak dianggap sebagai persetujuan untuk menjalankan perubahan database. Perlu persetujuan atas rancangan migrasi final setelah backup dan lingkungan uji memenuhi seluruh gerbang di atas.
