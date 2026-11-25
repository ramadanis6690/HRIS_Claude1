-- Padanan scripts/siapkan-db.sh untuk mesin tanpa bash (Windows): dua role dan
-- basis data `hris` untuk pengembangan. Dijalankan sekali sebagai superuser:
--
--   psql -U postgres -v sandi_pemilik=GANTI1 -v sandi_app=GANTI2 -f scripts/siapkan-db.sql
--
-- Kata sandi cukup huruf dan angka, supaya bisa ditulis apa adanya di DATABASE_URL.
-- Aman dijalankan ulang selama basis data `hris` belum ada.
\set ON_ERROR_STOP on

SELECT NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hris_pemilik') AS buat_pemilik,
       NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hris_app') AS buat_app,
       NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'hris') AS buat_db \gset

\if :buat_pemilik
  CREATE ROLE hris_pemilik LOGIN;
\endif
\if :buat_app
  CREATE ROLE hris_app LOGIN;
\endif

ALTER ROLE hris_pemilik PASSWORD :'sandi_pemilik';
ALTER ROLE hris_app PASSWORD :'sandi_app';
-- 001 menjalankan ALTER ROLE hris_app SET timezone. Di PostgreSQL 16 itu butuh
-- CREATEROLE ditambah ADMIN atas hris_app. INHERIT/SET FALSE: pemilik tidak
-- ikut memakai hak hris_app, hanya boleh mengatur role itu.
ALTER ROLE hris_pemilik CREATEROLE;
GRANT hris_app TO hris_pemilik WITH ADMIN TRUE, INHERIT FALSE, SET FALSE;

\if :buat_db
  CREATE DATABASE hris OWNER hris_pemilik ENCODING 'UTF8' TEMPLATE template0;
\endif

\connect hris
-- Ekstensi btree_gist dipasang superuser sekali per basis data.
CREATE EXTENSION IF NOT EXISTS btree_gist;
ALTER SCHEMA public OWNER TO hris_pemilik;

\echo
\echo 'Role dan basis data siap. Isi .env lalu jalankan: npm run migrasi'
