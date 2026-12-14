-- ============================================================================
-- Gadaikan - Skema Database MySQL/MariaDB untuk Laragon
-- Dibuat dari migrasi Laravel di Backend/database/migrations.
--
-- Cara pakai:
--   1. Buka Laragon -> Database (phpMyAdmin/HeidiSQL), atau jalankan:
--        mysql -u root < Database/gadaikan_laragon.sql
--   2. Database yang dibuat: gadaikan
--   3. Di Backend/.env gunakan:
--        DB_CONNECTION=mysql
--        DB_HOST=127.0.0.1
--        DB_PORT=3306
--        DB_DATABASE=gadaikan
--        DB_USERNAME=root
--        DB_PASSWORD=
--
-- Script ini membuat tabel + data demo (admin, kategori, simulasi, outlet,
-- promo, FAQ). Aman dijalankan ulang: tabel memakai IF NOT EXISTS dan data
-- memakai ON DUPLICATE KEY / WHERE NOT EXISTS.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `gadaikan`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `gadaikan`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------------
-- 1. users
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `users` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) DEFAULT NULL,
  `phone` varchar(255) NOT NULL,
  `password` varchar(255) NOT NULL,
  `role` varchar(255) NOT NULL DEFAULT 'customer',
  `remember_token` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email_unique` (`email`),
  UNIQUE KEY `users_phone_unique` (`phone`),
  KEY `users_role_index` (`role`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. personal_access_tokens (Laravel Sanctum)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `personal_access_tokens` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `tokenable_type` varchar(255) NOT NULL,
  `tokenable_id` bigint unsigned NOT NULL,
  `name` varchar(255) NOT NULL,
  `token` varchar(64) NOT NULL,
  `abilities` text,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. user_profiles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `user_profiles` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `address` varchar(255) DEFAULT NULL,
  `avatar_path` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_profiles_user_id_unique` (`user_id`),
  CONSTRAINT `user_profiles_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. categories
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `categories` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(255) NOT NULL,
  `name` varchar(255) NOT NULL,
  `description` text,
  `requirements` json DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `categories_code_unique` (`code`),
  KEY `categories_is_active_index` (`is_active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. pawn_applications
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pawn_applications` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `category_id` bigint unsigned NOT NULL,
  `code` varchar(255) NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'submitted',
  `item_title` varchar(255) NOT NULL,
  `item_details` json DEFAULT NULL,
  `estimated_user_value` decimal(15,2) DEFAULT NULL,
  `preferred_tenor_days` smallint unsigned DEFAULT NULL,
  `admin_note` text,
  `submitted_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `pawn_applications_code_unique` (`code`),
  KEY `pawn_applications_status_index` (`status`),
  KEY `pawn_applications_user_id_status_index` (`user_id`,`status`),
  KEY `pawn_applications_status_created_at_index` (`status`,`created_at`),
  CONSTRAINT `pawn_applications_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `pawn_applications_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 6. pawn_items
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pawn_items` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `pawn_application_id` bigint unsigned NOT NULL,
  `details` json NOT NULL,
  `condition_notes` text,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `pawn_items_pawn_application_id_foreign` FOREIGN KEY (`pawn_application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 7. pawn_documents (berkas privat)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pawn_documents` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `pawn_application_id` bigint unsigned DEFAULT NULL,
  `uploaded_by` bigint unsigned DEFAULT NULL,
  `label` varchar(255) NOT NULL,
  `file_name` varchar(255) NOT NULL,
  `path` varchar(255) NOT NULL,
  `mime_type` varchar(100) NOT NULL,
  `size_bytes` bigint unsigned NOT NULL,
  `is_sensitive` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `pawn_documents_pawn_application_id_is_sensitive_index` (`pawn_application_id`,`is_sensitive`),
  CONSTRAINT `pawn_documents_pawn_application_id_foreign` FOREIGN KEY (`pawn_application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE CASCADE,
  CONSTRAINT `pawn_documents_uploaded_by_foreign` FOREIGN KEY (`uploaded_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 8. pawn_assessments
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pawn_assessments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `pawn_application_id` bigint unsigned NOT NULL,
  `assessed_by` bigint unsigned NOT NULL,
  `assessed_value` decimal(15,2) NOT NULL,
  `plafon_percentage` decimal(5,2) DEFAULT NULL,
  `approved_principal` decimal(15,2) NOT NULL,
  `service_fee` decimal(15,2) NOT NULL DEFAULT '0.00',
  `tenor_days` smallint unsigned NOT NULL,
  `start_date` date NOT NULL,
  `due_date` date NOT NULL,
  `customer_note` text,
  `internal_note` text,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `pawn_assessments_pawn_application_id_unique` (`pawn_application_id`),
  CONSTRAINT `pawn_assessments_pawn_application_id_foreign` FOREIGN KEY (`pawn_application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE CASCADE,
  CONSTRAINT `pawn_assessments_assessed_by_foreign` FOREIGN KEY (`assessed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 9. pawn_offers
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pawn_offers` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `pawn_application_id` bigint unsigned NOT NULL,
  `pawn_assessment_id` bigint unsigned NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'pending',
  `decided_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `pawn_offers_status_index` (`status`),
  CONSTRAINT `pawn_offers_pawn_application_id_foreign` FOREIGN KEY (`pawn_application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE CASCADE,
  CONSTRAINT `pawn_offers_pawn_assessment_id_foreign` FOREIGN KEY (`pawn_assessment_id`) REFERENCES `pawn_assessments` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 10. pawn_transactions
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `pawn_transactions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `pawn_application_id` bigint unsigned NOT NULL,
  `code` varchar(255) NOT NULL,
  `principal_amount` decimal(15,2) NOT NULL,
  `fee_amount` decimal(15,2) NOT NULL DEFAULT '0.00',
  `paid_amount` decimal(15,2) NOT NULL DEFAULT '0.00',
  `tenor_days` smallint unsigned NOT NULL,
  `start_date` date NOT NULL,
  `due_date` date NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'active',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `pawn_transactions_pawn_application_id_unique` (`pawn_application_id`),
  UNIQUE KEY `pawn_transactions_code_unique` (`code`),
  KEY `pawn_transactions_due_date_index` (`due_date`),
  KEY `pawn_transactions_status_index` (`status`),
  KEY `pawn_transactions_user_id_status_index` (`user_id`,`status`),
  CONSTRAINT `pawn_transactions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `pawn_transactions_pawn_application_id_foreign` FOREIGN KEY (`pawn_application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 11. payments
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `payments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `pawn_transaction_id` bigint unsigned NOT NULL,
  `recorded_by` bigint unsigned NOT NULL,
  `amount` decimal(15,2) NOT NULL,
  `method` varchar(255) NOT NULL,
  `is_demo` tinyint(1) NOT NULL DEFAULT '1',
  `status` varchar(255) NOT NULL DEFAULT 'recorded',
  `note` text,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `payments_pawn_transaction_id_created_at_index` (`pawn_transaction_id`,`created_at`),
  CONSTRAINT `payments_pawn_transaction_id_foreign` FOREIGN KEY (`pawn_transaction_id`) REFERENCES `pawn_transactions` (`id`) ON DELETE CASCADE,
  CONSTRAINT `payments_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 12. outlets
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `outlets` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `address` varchar(255) NOT NULL,
  `city` varchar(255) NOT NULL,
  `hours` varchar(255) NOT NULL,
  `phone` varchar(255) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `is_demo` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 13. promotions
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `promotions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `title` varchar(255) NOT NULL,
  `period` varchar(255) NOT NULL,
  `summary` text NOT NULL,
  `terms` text NOT NULL,
  `badge_text` varchar(255) NOT NULL DEFAULT 'Informasi',
  `is_demo` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 14. notifications
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `notifications` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `type` varchar(255) NOT NULL DEFAULT 'general',
  `title` varchar(255) NOT NULL,
  `body` text NOT NULL,
  `application_id` bigint unsigned DEFAULT NULL,
  `transaction_id` bigint unsigned DEFAULT NULL,
  `read_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `notifications_type_index` (`type`),
  KEY `notifications_user_id_read_at_created_at_index` (`user_id`,`read_at`,`created_at`),
  CONSTRAINT `notifications_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `notifications_application_id_foreign` FOREIGN KEY (`application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE SET NULL,
  CONSTRAINT `notifications_transaction_id_foreign` FOREIGN KEY (`transaction_id`) REFERENCES `pawn_transactions` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 15. application_status_histories
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `application_status_histories` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `pawn_application_id` bigint unsigned NOT NULL,
  `status` varchar(255) NOT NULL,
  `title` varchar(255) NOT NULL,
  `note` text,
  `changed_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `application_status_histories_status_index` (`status`),
  KEY `application_status_histories_pawn_application_id_created_at_index` (`pawn_application_id`,`created_at`),
  CONSTRAINT `application_status_histories_pawn_application_id_foreign` FOREIGN KEY (`pawn_application_id`) REFERENCES `pawn_applications` (`id`) ON DELETE CASCADE,
  CONSTRAINT `application_status_histories_changed_by_foreign` FOREIGN KEY (`changed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 16. admin_activity_logs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `admin_activity_logs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `actor_id` bigint unsigned NOT NULL,
  `action` varchar(255) NOT NULL,
  `subject_type` varchar(255) DEFAULT NULL,
  `subject_id` bigint unsigned DEFAULT NULL,
  `metadata` json DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `admin_activity_logs_actor_id_created_at_index` (`actor_id`,`created_at`),
  KEY `admin_activity_logs_subject_type_subject_id_index` (`subject_type`,`subject_id`),
  CONSTRAINT `admin_activity_logs_actor_id_foreign` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 17. faqs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `faqs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `question` text NOT NULL,
  `answer` text NOT NULL,
  `category` varchar(50) NOT NULL DEFAULT 'Umum',
  `is_demo` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 18. simulation_configs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `simulation_configs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `plafon_percentage_by_category` json NOT NULL,
  `fee_rate_per_period` decimal(8,5) NOT NULL,
  `period_days` smallint unsigned NOT NULL,
  `allowed_tenor_days` json NOT NULL,
  `min_estimated_value` decimal(15,2) NOT NULL,
  `max_estimated_value` decimal(15,2) NOT NULL,
  `disclaimer` text NOT NULL,
  `is_demo` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Tabel migrations: agar `php artisan migrate` tidak membuat ulang tabel
-- setelah SQL ini diimpor. `migrate:fresh` tetap dapat dipakai.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `migrations` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) NOT NULL,
  `batch` int NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `migrations` (`migration`, `batch`)
SELECT * FROM (
  SELECT '0001_01_01_000000_create_users_table' AS migration, 1 AS batch
  UNION ALL SELECT '0001_01_01_000002_create_personal_access_tokens_table', 1
  UNION ALL SELECT '0001_01_01_000010_create_user_profiles_table', 1
  UNION ALL SELECT '0001_01_01_000011_create_categories_table', 1
  UNION ALL SELECT '0001_01_01_000020_create_pawn_applications_table', 1
  UNION ALL SELECT '0001_01_01_000021_create_pawn_items_table', 1
  UNION ALL SELECT '0001_01_01_000022_create_pawn_documents_table', 1
  UNION ALL SELECT '0001_01_01_000023_create_pawn_assessments_table', 1
  UNION ALL SELECT '0001_01_01_000024_create_pawn_offers_table', 1
  UNION ALL SELECT '0001_01_01_000025_create_pawn_transactions_table', 1
  UNION ALL SELECT '0001_01_01_000026_create_payments_table', 1
  UNION ALL SELECT '0001_01_01_000030_create_outlets_table', 1
  UNION ALL SELECT '0001_01_01_000031_create_promotions_table', 1
  UNION ALL SELECT '0001_01_01_000032_create_notifications_table', 1
  UNION ALL SELECT '0001_01_01_000033_create_application_status_histories_table', 1
  UNION ALL SELECT '0001_01_01_000034_create_admin_activity_logs_table', 1
  UNION ALL SELECT '0001_01_01_000035_create_faqs_table', 1
  UNION ALL SELECT '0001_01_01_000036_create_simulation_configs_table', 1
  UNION ALL SELECT '2026_12_14_000001_add_category_to_faqs_table', 1
) AS seed
WHERE NOT EXISTS (
  SELECT 1 FROM `migrations` m WHERE m.migration = seed.migration
);

-- ----------------------------------------------------------------------------
-- DATA DEMO
-- Password untuk admin.demo dan pelanggan.demo: demo1234
-- ----------------------------------------------------------------------------
INSERT INTO `users` (`name`, `email`, `phone`, `password`, `role`, `created_at`, `updated_at`)
VALUES
  ('Admin Demo', 'admin.demo@gadaikan.test', '081200000000',
   '$2y$10$hm6XdGzW07XGEtW5lwOzfeI59NtnjrZrHFWE7A7QzehESr0mu3umO', 'admin', NOW(), NOW()),
  ('Pelanggan Demo', 'pelanggan.demo@gadaikan.test', '081234567890',
   '$2y$10$hm6XdGzW07XGEtW5lwOzfeI59NtnjrZrHFWE7A7QzehESr0mu3umO', 'customer', NOW(), NOW())
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `role` = VALUES(`role`),
  `updated_at` = NOW();

INSERT INTO `user_profiles` (`user_id`, `address`, `created_at`, `updated_at`)
SELECT u.id,
       IF(u.role = 'admin', NULL, 'Jl. Contoh No. 1, Jakarta (alamat demo)'),
       NOW(), NOW()
FROM `users` u
WHERE u.email IN ('admin.demo@gadaikan.test', 'pelanggan.demo@gadaikan.test')
  AND NOT EXISTS (SELECT 1 FROM `user_profiles` p WHERE p.user_id = u.id);

INSERT INTO `categories` (`code`, `name`, `description`, `requirements`, `is_active`, `created_at`, `updated_at`)
VALUES
  ('elektronik', 'Elektronik', 'Ponsel, laptop, kamera, dan perangkat gadget lain.',
   JSON_ARRAY('Jenis, merek, dan model perangkat', 'Kondisi fisik dan fungsi',
              'Kelengkapan (charger, dus, aksesori)', 'Foto barang dari beberapa sisi'),
   1, NOW(), NOW()),
  ('emas', 'Emas', 'Perhiasan atau emas batangan.',
   JSON_ARRAY('Jenis emas/perhiasan dan perkiraan berat', 'Kadar/karat bila diketahui',
              'Foto barang dengan pencahayaan jelas', 'Bukti pembelian/sertifikat bila tersedia'),
   1, NOW(), NOW()),
  ('bpkb', 'BPKB Kendaraan', 'Pengajuan dengan dokumen kendaraan.',
   JSON_ARRAY('Jenis kendaraan, merek/model, dan tahun',
              'Nomor polisi serta nama pemilik sesuai dokumen',
              'Foto BPKB dan dokumen pendukung',
              'Foto kendaraan tampak depan/samping'),
   1, NOW(), NOW())
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `description` = VALUES(`description`),
  `requirements` = VALUES(`requirements`),
  `is_active` = VALUES(`is_active`),
  `updated_at` = NOW();

INSERT INTO `simulation_configs`
  (`id`, `plafon_percentage_by_category`, `fee_rate_per_period`, `period_days`,
   `allowed_tenor_days`, `min_estimated_value`, `max_estimated_value`,
   `disclaimer`, `is_demo`, `created_at`, `updated_at`)
VALUES
  (1,
   JSON_OBJECT('elektronik', 0.70, 'emas', 0.85, 'bpkb', 0.75),
   0.01500, 15, JSON_ARRAY(15, 30, 60, 90), 300000.00, 100000000.00,
   'Hasil simulasi, bukan penawaran final. Tarif dan plafon akhir ditentukan setelah pemeriksaan fisik dan dokumen.',
   1, NOW(), NOW())
ON DUPLICATE KEY UPDATE
  `plafon_percentage_by_category` = VALUES(`plafon_percentage_by_category`),
  `fee_rate_per_period` = VALUES(`fee_rate_per_period`),
  `period_days` = VALUES(`period_days`),
  `allowed_tenor_days` = VALUES(`allowed_tenor_days`),
  `min_estimated_value` = VALUES(`min_estimated_value`),
  `max_estimated_value` = VALUES(`max_estimated_value`),
  `disclaimer` = VALUES(`disclaimer`),
  `is_demo` = VALUES(`is_demo`),
  `updated_at` = NOW();

INSERT INTO `outlets` (`name`, `address`, `city`, `hours`, `phone`, `is_demo`, `created_at`, `updated_at`)
SELECT 'Gadaikan Cabang Jambi',
       'Jl. H. Adam Malik No. 88, Kota Jambi',
       'Jambi', 'Senin - Jumat, 09.00 - 16.00 WIB', '08117456322', 1, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM `outlets` WHERE `name` = 'Gadaikan Cabang Jambi');

INSERT INTO `promotions` (`title`, `period`, `summary`, `terms`, `badge_text`, `is_demo`, `created_at`, `updated_at`)
SELECT 'Promo Desember: Hadiah Emas 10 Gram', '1 - 31 Desember 2026',
       'Ajukan gadai di Gadaikan Cabang Jambi selama Desember 2026 dan dapatkan hadiah emas 10 gram untuk pengajuan terpilih.',
       'Berlaku 1 - 31 Desember 2026. Minimal nilai pinjaman Rp5.000.000 dan pengajuan disetujui. Hadiah diberikan setelah akad selesai. Syarat dan ketentuan berlaku.',
       'Promo Desember', 1, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM `promotions` WHERE `title` = 'Promo Desember: Hadiah Emas 10 Gram');

INSERT INTO `faqs` (`question`, `answer`, `category`, `is_demo`, `created_at`, `updated_at`)
SELECT seed.question, seed.answer, seed.category, 1, NOW(), NOW()
FROM (
  SELECT 'Apakah data di aplikasi ini nyata?' AS question,
         'Data yang ditampilkan merupakan data simulasi untuk keperluan pengujian dan pengembangan aplikasi. Tidak terdapat transaksi gadai atau pembayaran uang sungguhan.' AS answer,
         'Umum' AS category
  UNION ALL SELECT 'Apa itu aplikasi Gadaikan?',
         'Gadaikan merupakan platform digital yang dirancang untuk memudahkan pengguna dalam melakukan pengajuan gadai barang secara online melalui perangkat mobile.',
         'Umum'
  UNION ALL SELECT 'Barang apa saja yang bisa digadaikan?',
         'Gadaikan menyediakan kategori pengajuan untuk barang elektronik, emas, dan BPKB kendaraan.',
         'Pengajuan Gadai'
  UNION ALL SELECT 'Bagaimana cara mengajukan gadai?',
         'Pilih kategori barang, lengkapi informasi barang, unggah foto atau dokumen yang diperlukan, kemudian kirim pengajuan melalui aplikasi.',
         'Pengajuan Gadai'
  UNION ALL SELECT 'Apakah pengajuan gadai bisa dilakukan secara online?',
         'Pengguna dapat mengisi dan mengirimkan data pengajuan melalui aplikasi tanpa harus mengisi formulir secara manual.',
         'Pengajuan Gadai'
  UNION ALL SELECT 'Bagaimana cara mengetahui status pengajuan?',
         'Pengguna dapat memantau perkembangan pengajuan melalui menu Pengajuan.',
         'Status Pengajuan'
  UNION ALL SELECT 'Apa yang terjadi jika pengajuan ditolak?',
         'Status pengajuan akan menampilkan hasil pemeriksaan. Pengguna dapat melihat kembali informasi pengajuannya.',
         'Status Pengajuan'
  UNION ALL SELECT 'Bagaimana cara mengubah data profil?',
         'Buka menu Profil, pilih Ubah Data Profil, kemudian sesuaikan informasi yang ingin diperbarui.',
         'Akun dan Profil'
  UNION ALL SELECT 'Apakah saya bisa mengganti nomor telepon?',
         'Pengguna dapat memperbarui informasi profil melalui menu pengaturan profil apabila fitur tersebut tersedia.',
         'Akun dan Profil'
  UNION ALL SELECT 'Apakah data pribadi saya aman?',
         'Aplikasi Gadaikan dirancang dengan memperhatikan keamanan informasi pengguna. Namun, pada versi prototipe ini, fitur keamanan dan pengelolaan data masih dalam tahap pengembangan.',
         'Keamanan dan Privasi'
) AS seed
WHERE NOT EXISTS (SELECT 1 FROM `faqs` f WHERE f.question = seed.question);

SET FOREIGN_KEY_CHECKS = 1;

-- Selesai. Akun demo:
--   Admin    : admin.demo@gadaikan.test / demo1234
--   Customer : pelanggan.demo@gadaikan.test / demo1234
