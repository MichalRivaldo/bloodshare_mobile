-- ============================================================
-- Migrasi Tambahan: Role Admin & Status Blokir User
-- Jalankan SQL ini di tab SQL phpMyAdmin (database `bloodshare`)
-- jika sebelumnya Anda sudah meng-import schema.sql awal.
-- ============================================================

USE `bloodshare`;

-- 1. Tambah kolom is_active di tabel users (abaikan jika sudah ada)
ALTER TABLE `users`
  ADD COLUMN IF NOT EXISTS `is_active` TINYINT(1) NOT NULL DEFAULT 1
  COMMENT '1=aktif, 0=diblokir admin'
  AFTER `is_verified`;

-- 2. Tambah akun admin default (email: admin@bloodshare.test | password: Password123!)
INSERT IGNORE INTO `users`
  (`nama_lengkap`, `email`, `password_hash`, `no_telepon`, `golongan_darah`, `rhesus`, `kota`, `alamat`, `tanggal_lahir`, `jenis_kelamin`, `is_donor_aktif`, `total_donasi`, `is_verified`, `is_active`, `role`)
VALUES
  ('Admin BloodShare', 'admin@bloodshare.test', '$2b$10$DTST7Z05umICTZ93bxJdCu1KV0DfQJXoGYe/EDaj4wDl3dP/fi4gi', '081234567099', 'O', '+', 'Jakarta', 'Kantor BloodShare, Jakarta', '1990-01-01', 'L', 0, 0, 1, 1, 'admin');
