# Tenggat (Supabase + Vercel)

Alur: Browser (Vercel) -> Supabase Auth (JWT) -> PostgREST -> RLS -> PostgreSQL.
Hapus akun lewat Edge Function; secret hanya ada di server.

## Langkah
1. Buat project di supabase.com. SQL Editor: jalankan `supabase/schema.sql` sekali.
2. Authentication: aktifkan Confirm email, minimal kata sandi 8.
3. Isi `config.js` dengan Project URL dan publishable key.
4. Upload folder ke repo GitHub, lalu di Vercel: Add New > Project > import (Framework: Other, tanpa build).
5. Supabase > Authentication > URL Configuration: isi Site URL dengan alamat Vercel.
6. Edge Functions: deploy `delete-account` (isi dari index.ts), set secret `SITE_URL` = alamat Vercel
   tanpa garis miring di akhir, dan matikan "Verify JWT with legacy secret" (token diperiksa di dalam fungsi).

## Uji keamanan (screenshot untuk laporan)
1. Daftar akun A, tambah tugas. Daftar akun B: tugas A tidak boleh terlihat.
2. Tanpa login: `curl "URL/rest/v1/tasks?select=*" -H "apikey: PUBLISHABLE_KEY"` harus ditolak (permission denied).
3. Table Editor: cek `profiles` dan `audit_log` terisi otomatis oleh trigger.
