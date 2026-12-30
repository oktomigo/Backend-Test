-- =============================================================
--  Sistem Pembelian Tiket Bioskop Online
--  Database : PostgreSQL
--  File     : database.sql
--
--  Cara pakai:
--    psql -U <username> -d <dbname> -f database.sql
--  atau dari psql shell:
--    \i /path/to/database.sql
--
--  File ini HANYA berisi DDL + data seed (siap import).
--  Tidak ada logika aplikasi di sini.
-- =============================================================

-- -------------------------------------------------------
-- DROP TABLES (urutan terbalik dari FK dependency)
-- -------------------------------------------------------
DROP TABLE IF EXISTS riwayat_pembatalan_jadwal CASCADE;
DROP TABLE IF EXISTS pengembalian_dana          CASCADE;
DROP TABLE IF EXISTS tiket                      CASCADE;
DROP TABLE IF EXISTS pembayaran                 CASCADE;
DROP TABLE IF EXISTS booking_kursi              CASCADE;
DROP TABLE IF EXISTS booking                    CASCADE;
DROP TABLE IF EXISTS jadwal_kursi               CASCADE;
DROP TABLE IF EXISTS jadwal_tayang              CASCADE;
DROP TABLE IF EXISTS kursi                      CASCADE;
DROP TABLE IF EXISTS studio                     CASCADE;
DROP TABLE IF EXISTS film                       CASCADE;
DROP TABLE IF EXISTS pengguna_admin             CASCADE;
DROP TABLE IF EXISTS pengguna                   CASCADE;
DROP TABLE IF EXISTS bioskop                    CASCADE;
DROP TABLE IF EXISTS kota                       CASCADE;


-- -------------------------------------------------------
-- EXTENSION
-- -------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS "pgcrypto";


-- =============================================================
-- DDL — MASTER DATA
-- =============================================================

CREATE TABLE kota (
    id                  VARCHAR(24)  PRIMARY KEY,
    nama                VARCHAR(100) NOT NULL,
    propinsi            VARCHAR(100) NOT NULL,
    status              BOOLEAN      NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP    NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP    NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  kota                   IS 'Master data kota tempat bioskop beroperasi';
COMMENT ON COLUMN kota.id                IS 'Primary key VARCHAR(24)';
COMMENT ON COLUMN kota.nama              IS 'Nama kota (contoh: Jakarta, Surabaya)';
COMMENT ON COLUMN kota.propinsi          IS 'Provinsi tempat kota berada';
COMMENT ON COLUMN kota.status            IS 'TRUE = kota aktif ditampilkan di sistem';


CREATE TABLE bioskop (
    id                  VARCHAR(24)  PRIMARY KEY,
    id_kota             VARCHAR(24)  NOT NULL REFERENCES kota(id) ON DELETE RESTRICT,
    nama                VARCHAR(100) NOT NULL,
    alamat              TEXT         NOT NULL,
    telepon             VARCHAR(20),
    status              BOOLEAN      NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP    NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP    NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  bioskop          IS 'Data bioskop per kota';
COMMENT ON COLUMN bioskop.id_kota  IS 'FK ke kota';
COMMENT ON COLUMN bioskop.status   IS 'TRUE = bioskop aktif';


CREATE TABLE studio (
    id                  VARCHAR(24)  PRIMARY KEY,
    id_bioskop          VARCHAR(24)  NOT NULL REFERENCES bioskop(id) ON DELETE RESTRICT,
    nama                VARCHAR(100) NOT NULL,
    total_kursi         INT          NOT NULL CHECK (total_kursi > 0),
    status              BOOLEAN      NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP    NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP    NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  studio             IS 'Studio/aula di dalam satu bioskop';
COMMENT ON COLUMN studio.id_bioskop  IS 'FK ke bioskop';
COMMENT ON COLUMN studio.total_kursi IS 'Jumlah total kursi aktif dalam studio';


CREATE TABLE kursi (
    id                  VARCHAR(24) PRIMARY KEY,
    id_studio           VARCHAR(24) NOT NULL REFERENCES studio(id) ON DELETE RESTRICT,
    label_baris         VARCHAR(5)  NOT NULL,
    nomor_kursi         INT         NOT NULL CHECK (nomor_kursi > 0),
    kode_kursi          VARCHAR(10) NOT NULL,
    status              BOOLEAN     NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP   NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP   NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24),
    UNIQUE (id_studio, kode_kursi)
);
COMMENT ON TABLE  kursi            IS 'Kursi fisik di dalam studio; data statis';
COMMENT ON COLUMN kursi.label_baris  IS 'Label baris (A, B, C, ...)';
COMMENT ON COLUMN kursi.kode_kursi   IS 'Kode gabungan baris+nomor unik per studio (A1, B12)';


CREATE TABLE film (
    id                  VARCHAR(24)   PRIMARY KEY,
    judul               VARCHAR(200)  NOT NULL,
    keterangan          TEXT,
    durasi_menit        INT           NOT NULL CHECK (durasi_menit > 0),
    genre               VARCHAR(100),
    rating              VARCHAR(10),
    url_poster          TEXT,
    tanggal_rilis       DATE,
    tanggal_berakhir    DATE,
    status              BOOLEAN       NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP     NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP     NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  film             IS 'Master data film yang ditayangkan di bioskop';
COMMENT ON COLUMN film.url_poster  IS 'URL gambar poster film';
COMMENT ON COLUMN film.rating      IS 'Rating usia: SU | 13+ | 17+ | 21+';


-- =============================================================
-- DDL — USER & ADMIN
-- =============================================================

CREATE TABLE pengguna (
    id                  VARCHAR(24)  PRIMARY KEY,
    nama                VARCHAR(100) NOT NULL,
    email               VARCHAR(150) NOT NULL UNIQUE,
    password_hash       VARCHAR(250) NOT NULL,
    telepon             VARCHAR(20),
    status              BOOLEAN      NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP    NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP    NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  pengguna               IS 'Akun pengguna aplikasi';
COMMENT ON COLUMN pengguna.email         IS 'Email unik, digunakan untuk login';
COMMENT ON COLUMN pengguna.password_hash IS 'Password yang sudah di-hash (bcrypt cost 10)';
COMMENT ON COLUMN pengguna.status        IS 'TRUE = akun aktif';


CREATE TABLE pengguna_admin (
    id                  VARCHAR(24)  PRIMARY KEY,
    id_bioskop          VARCHAR(24)  REFERENCES bioskop(id) ON DELETE SET NULL,
    nama                VARCHAR(100) NOT NULL,
    email               VARCHAR(150) NOT NULL UNIQUE,
    password_hash       VARCHAR(250) NOT NULL,
    role                VARCHAR(30)  NOT NULL DEFAULT 'bioskop_admin',
    status              BOOLEAN      NOT NULL DEFAULT TRUE,
    dibuat_pada         TIMESTAMP    NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP    NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24),
    CONSTRAINT chk_admin_role CHECK (role IN ('superadmin', 'bioskop_admin', 'staff'))
);
COMMENT ON TABLE  pengguna_admin            IS 'Akun admin yang mengelola bioskop dan jadwal';
COMMENT ON COLUMN pengguna_admin.id_bioskop IS 'FK ke bioskop; NULL jika superadmin lintas bioskop';
COMMENT ON COLUMN pengguna_admin.role       IS 'Role: superadmin | bioskop_admin | staff';


-- =============================================================
-- DDL — JADWAL & KURSI PER JADWAL
-- =============================================================

CREATE TABLE jadwal_tayang (
    id                  VARCHAR(24)   PRIMARY KEY,
    id_bioskop          VARCHAR(24)   NOT NULL REFERENCES bioskop(id)  ON DELETE RESTRICT,
    id_studio           VARCHAR(24)   NOT NULL REFERENCES studio(id)   ON DELETE RESTRICT,
    id_film             VARCHAR(24)   NOT NULL REFERENCES film(id)     ON DELETE RESTRICT,
    tanggal_tayang      DATE          NOT NULL,
    waktu_mulai         TIME          NOT NULL,
    harga_tiket         DECIMAL(10,2) NOT NULL CHECK (harga_tiket >= 0),
    status              VARCHAR(20)   NOT NULL DEFAULT 'aktif',
    dibuat_pada         TIMESTAMP     NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP     NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24),
    CONSTRAINT chk_jadwal_status CHECK (status IN ('aktif', 'batal', 'selesai'))
);
COMMENT ON TABLE  jadwal_tayang          IS 'Jadwal tayang film di studio tertentu';
COMMENT ON COLUMN jadwal_tayang.status   IS 'Status: aktif | batal | selesai';


CREATE TABLE jadwal_kursi (
    id                  VARCHAR(24) PRIMARY KEY,
    id_jadwal_tayang    VARCHAR(24) NOT NULL REFERENCES jadwal_tayang(id) ON DELETE CASCADE,
    id_kursi            VARCHAR(24) NOT NULL REFERENCES kursi(id)         ON DELETE RESTRICT,
    status              VARCHAR(20) NOT NULL DEFAULT 'tersedia',
    dikunci_pada        TIMESTAMP,
    dikunci_oleh        VARCHAR(24) REFERENCES pengguna(id) ON DELETE SET NULL,
    dibuat_pada         TIMESTAMP   NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP   NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24),
    UNIQUE (id_jadwal_tayang, id_kursi),
    CONSTRAINT chk_jadwal_kursi_status CHECK (status IN ('tersedia', 'dikunci', 'diboking'))
);
COMMENT ON TABLE  jadwal_kursi              IS 'Status tiap kursi per jadwal; kunci pencegah double booking';
COMMENT ON COLUMN jadwal_kursi.status       IS 'Status: tersedia | dikunci | diboking';
COMMENT ON COLUMN jadwal_kursi.dikunci_pada IS 'Waktu kursi dikunci; NULL jika tersedia/diboking';
COMMENT ON COLUMN jadwal_kursi.dikunci_oleh IS 'FK ke pengguna yang mengunci kursi';


-- =============================================================
-- DDL — TRANSAKSI
-- =============================================================

CREATE TABLE booking (
    id                       VARCHAR(24)   PRIMARY KEY,
    id_pengguna              VARCHAR(24)   NOT NULL REFERENCES pengguna(id) ON DELETE RESTRICT,
    kode_booking             VARCHAR(20)   NOT NULL UNIQUE,
    status                   VARCHAR(20)   NOT NULL DEFAULT 'tertunda',
    total_tagihan            DECIMAL(10,2) NOT NULL CHECK (total_tagihan >= 0),
    batas_waktu_pembayaran   TIMESTAMP     NOT NULL,
    dibuat_pada              TIMESTAMP     NOT NULL DEFAULT NOW(),
    diperbaharui_pada        TIMESTAMP     NOT NULL DEFAULT NOW(),
    dibuat_oleh              VARCHAR(24),
    diperbaharui_oleh        VARCHAR(24),
    CONSTRAINT chk_booking_status CHECK (status IN ('tertunda', 'lunas', 'dibatalkan', 'kadaluarsa', 'dikembalikan'))
);
COMMENT ON TABLE  booking                        IS 'Transaksi pemesanan tiket oleh pengguna';
COMMENT ON COLUMN booking.kode_booking           IS 'Kode booking unik (contoh: BKG-20261230-0001)';
COMMENT ON COLUMN booking.status                 IS 'Status: tertunda | lunas | dibatalkan | kadaluarsa | dikembalikan';
COMMENT ON COLUMN booking.batas_waktu_pembayaran IS 'Batas waktu pembayaran (10 menit dari dibuat_pada)';


CREATE TABLE booking_kursi (
    id                  VARCHAR(24)   PRIMARY KEY,
    id_booking          VARCHAR(24)   NOT NULL REFERENCES booking(id)      ON DELETE RESTRICT,
    id_jadwal_kursi     VARCHAR(24)   NOT NULL REFERENCES jadwal_kursi(id) ON DELETE RESTRICT UNIQUE,
    harga               DECIMAL(10,2) NOT NULL CHECK (harga >= 0),
    dibuat_pada         TIMESTAMP     NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP     NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  booking_kursi                IS 'Detail kursi yang dipilih dalam satu booking';
COMMENT ON COLUMN booking_kursi.id_jadwal_kursi IS 'FK ke jadwal_kursi; UNIQUE → 1 slot hanya masuk 1 booking';
COMMENT ON COLUMN booking_kursi.harga           IS 'Snapshot harga kursi saat dipesan';


CREATE TABLE pembayaran (
    id                       VARCHAR(24)   PRIMARY KEY,
    id_booking               VARCHAR(24)   NOT NULL REFERENCES booking(id) ON DELETE RESTRICT UNIQUE,
    kode_pembayaran          VARCHAR(50)   NOT NULL UNIQUE,
    metode_pembayaran        VARCHAR(50)   NOT NULL,
    penyedia_pembayaran      VARCHAR(50),
    total_pembayaran         DECIMAL(10,2) NOT NULL CHECK (total_pembayaran >= 0),
    status                   VARCHAR(20)   NOT NULL DEFAULT 'menunggu',
    waktu_pembayaran         TIMESTAMP,
    batas_waktu_pembayaran   TIMESTAMP,
    dibuat_pada              TIMESTAMP     NOT NULL DEFAULT NOW(),
    diperbaharui_pada        TIMESTAMP     NOT NULL DEFAULT NOW(),
    dibuat_oleh              VARCHAR(24),
    diperbaharui_oleh        VARCHAR(24),
    CONSTRAINT chk_pembayaran_status    CHECK (status IN ('menunggu', 'berhasil', 'gagal', 'kadaluarsa')),
    CONSTRAINT chk_metode_pembayaran    CHECK (metode_pembayaran IN ('tunai', 'qris')),
    CONSTRAINT chk_penyedia_pembayaran  CHECK (penyedia_pembayaran IN ('gopay', 'bri', 'mandiri'))
);
COMMENT ON TABLE  pembayaran                       IS 'Data pembayaran untuk setiap transaksi booking';
COMMENT ON COLUMN pembayaran.id_booking            IS 'FK ke booking; UNIQUE → 1 booking = 1 pembayaran';
COMMENT ON COLUMN pembayaran.kode_pembayaran       IS 'Kode unik dari payment gateway';
COMMENT ON COLUMN pembayaran.metode_pembayaran     IS 'Metode: tunai | qris';
COMMENT ON COLUMN pembayaran.penyedia_pembayaran   IS 'Penyedia: gopay | bri | mandiri';
COMMENT ON COLUMN pembayaran.waktu_pembayaran      IS 'Waktu pembayaran dikonfirmasi berhasil';


CREATE TABLE tiket (
    id                        VARCHAR(24) PRIMARY KEY,
    id_booking                VARCHAR(24) NOT NULL REFERENCES booking(id)       ON DELETE RESTRICT,
    id_booking_kursi          VARCHAR(24) NOT NULL REFERENCES booking_kursi(id) ON DELETE RESTRICT UNIQUE,
    kode_tiket                VARCHAR(50) NOT NULL UNIQUE,
    qr_code_url               TEXT,
    status                    VARCHAR(20) NOT NULL DEFAULT 'aktif',
    waktu_tiket_diterbitkan   TIMESTAMP   NOT NULL DEFAULT NOW(),
    dibuat_pada               TIMESTAMP   NOT NULL DEFAULT NOW(),
    diperbaharui_pada         TIMESTAMP   NOT NULL DEFAULT NOW(),
    dibuat_oleh               VARCHAR(24),
    diperbaharui_oleh         VARCHAR(24),
    CONSTRAINT chk_tiket_status CHECK (status IN ('aktif', 'digunakan', 'dibatalkan'))
);
COMMENT ON TABLE  tiket                       IS 'Tiket yang diterbitkan setelah pembayaran berhasil';
COMMENT ON COLUMN tiket.id_booking_kursi      IS 'FK ke booking_kursi; UNIQUE → 1 kursi = 1 tiket';
COMMENT ON COLUMN tiket.kode_tiket            IS 'Kode tiket unik untuk verifikasi di bioskop';
COMMENT ON COLUMN tiket.qr_code_url           IS 'URL gambar QR Code untuk verifikasi di loket';
COMMENT ON COLUMN tiket.status                IS 'Status: aktif | digunakan | dibatalkan';


-- =============================================================
-- DDL — REFUND & PEMBATALAN
-- =============================================================

CREATE TABLE pengembalian_dana (
    id                                    VARCHAR(24)   PRIMARY KEY,
    id_booking                            VARCHAR(24)   NOT NULL REFERENCES booking(id)    ON DELETE RESTRICT,
    id_pembayaran                         VARCHAR(24)   NOT NULL REFERENCES pembayaran(id) ON DELETE RESTRICT UNIQUE,
    kode_pengembalian_dana                VARCHAR(50)   NOT NULL UNIQUE,
    alasan_pengembalian_data              TEXT,
    total_pengembalian_dana               DECIMAL(10,2) NOT NULL CHECK (total_pengembalian_dana >= 0),
    status                                VARCHAR(20)   NOT NULL DEFAULT 'menunggu',
    jumlah_percobaan_pengembalian         INT           NOT NULL DEFAULT 0,
    waktu_permintaan_pengembalian         TIMESTAMP     NOT NULL DEFAULT NOW(),
    waktu_pengembalian_selesai_diproses   TIMESTAMP,
    dibuat_pada                           TIMESTAMP     NOT NULL DEFAULT NOW(),
    diperbaharui_pada                     TIMESTAMP     NOT NULL DEFAULT NOW(),
    dibuat_oleh                           VARCHAR(24),
    diperbaharui_oleh                     VARCHAR(24),
    CONSTRAINT chk_pengembalian_status CHECK (status IN ('menunggu', 'berhasil', 'gagal', 'diproses'))
);
COMMENT ON TABLE  pengembalian_dana                                IS 'Data permintaan dan proses refund';
COMMENT ON COLUMN pengembalian_dana.id_pembayaran                  IS 'FK ke pembayaran; UNIQUE → 1 pembayaran = 1 refund';
COMMENT ON COLUMN pengembalian_dana.jumlah_percobaan_pengembalian  IS 'Jumlah retry jika refund ke payment gateway gagal';
COMMENT ON COLUMN pengembalian_dana.status                         IS 'Status: menunggu | berhasil | gagal | diproses';


CREATE TABLE riwayat_pembatalan_jadwal (
    id                  VARCHAR(24) PRIMARY KEY,
    id_jadwal_tayang    VARCHAR(24) NOT NULL REFERENCES jadwal_tayang(id)  ON DELETE RESTRICT UNIQUE,
    id_admin            VARCHAR(24) NOT NULL REFERENCES pengguna_admin(id) ON DELETE RESTRICT,
    alasan              TEXT,
    waktu_pembatalan    TIMESTAMP   NOT NULL DEFAULT NOW(),
    dibuat_pada         TIMESTAMP   NOT NULL DEFAULT NOW(),
    diperbaharui_pada   TIMESTAMP   NOT NULL DEFAULT NOW(),
    dibuat_oleh         VARCHAR(24),
    diperbaharui_oleh   VARCHAR(24)
);
COMMENT ON TABLE  riwayat_pembatalan_jadwal              IS 'Log audit pembatalan jadwal oleh admin; memicu refund massal';
COMMENT ON COLUMN riwayat_pembatalan_jadwal.id_jadwal_tayang IS 'FK ke jadwal_tayang; UNIQUE → satu jadwal hanya bisa dibatalkan sekali';
COMMENT ON COLUMN riwayat_pembatalan_jadwal.id_admin         IS 'FK ke pengguna_admin yang melakukan pembatalan';


-- =============================================================
-- INDEXES
-- =============================================================

CREATE INDEX idx_jadwal_tayang_tanggal    ON jadwal_tayang(tanggal_tayang);
CREATE INDEX idx_jadwal_tayang_id_film    ON jadwal_tayang(id_film);
CREATE INDEX idx_jadwal_tayang_id_bioskop ON jadwal_tayang(id_bioskop);
CREATE INDEX idx_jadwal_tayang_status     ON jadwal_tayang(status);

-- Index untuk seat locking: sering di-query berdasarkan jadwal dan status
CREATE INDEX idx_jadwal_kursi_id_jadwal ON jadwal_kursi(id_jadwal_tayang);
CREATE INDEX idx_jadwal_kursi_status    ON jadwal_kursi(status);
-- Partial index khusus kursi dikunci (untuk cron job expired lock)
CREATE INDEX idx_jadwal_kursi_dikunci_pada ON jadwal_kursi(dikunci_pada) WHERE status = 'dikunci';

CREATE INDEX idx_booking_id_pengguna  ON booking(id_pengguna);
CREATE INDEX idx_booking_status       ON booking(status);
-- Partial index untuk cron job booking kadaluarsa
CREATE INDEX idx_booking_batas_waktu  ON booking(batas_waktu_pembayaran) WHERE status = 'tertunda';

CREATE INDEX idx_pembayaran_id_booking ON pembayaran(id_booking);
CREATE INDEX idx_pembayaran_status     ON pembayaran(status);

CREATE INDEX idx_tiket_id_booking      ON tiket(id_booking);

CREATE INDEX idx_pengembalian_id_booking ON pengembalian_dana(id_booking);
CREATE INDEX idx_pengembalian_status     ON pengembalian_dana(status);


-- =============================================================
-- SEED DATA
-- =============================================================

-- -------------------------------------------------------
-- Kota (5 data)
-- -------------------------------------------------------
INSERT INTO kota (id, nama, propinsi) VALUES
    ('KOTA001', 'Jakarta',  'DKI Jakarta'),
    ('KOTA002', 'Surabaya', 'Jawa Timur'),
    ('KOTA003', 'Bandung',  'Jawa Barat'),
    ('KOTA004', 'Medan',    'Sumatera Utara'),
    ('KOTA005', 'Makassar', 'Sulawesi Selatan');


-- -------------------------------------------------------
-- Bioskop (5 data)
-- -------------------------------------------------------
INSERT INTO bioskop (id, id_kota, nama, alamat, telepon) VALUES
    ('BSKP001', 'KOTA001', 'CGV Grand Indonesia',
     'Jl. M.H. Thamrin No.1, Jakarta Pusat', '021-23580200'),
    ('BSKP002', 'KOTA001', 'XXI Plaza Senayan',
     'Jl. Asia Afrika No.8, Jakarta Pusat', '021-57851111'),
    ('BSKP003', 'KOTA002', 'CGV Tunjungan Plaza',
     'Jl. Tunjungan No.86, Surabaya', '031-99214080'),
    ('BSKP004', 'KOTA003', 'CGV Paris Van Java',
     'Jl. Sukajadi No.137-139, Bandung', '022-82062020'),
    ('BSKP005', 'KOTA004', 'XXI Sun Plaza Medan',
     'Jl. K.H. Zainul Arifin No.7, Medan', '061-45200111');


-- -------------------------------------------------------
-- Studio (5 data, semua di BSKP001 agar ada kursi untuk jadwal)
-- -------------------------------------------------------
INSERT INTO studio (id, id_bioskop, nama, total_kursi) VALUES
    ('STDO001', 'BSKP001', 'Studio 1',    80),
    ('STDO002', 'BSKP001', 'Studio 2',    80),
    ('STDO003', 'BSKP001', 'IMAX',       120),
    ('STDO004', 'BSKP002', 'Studio 1',    80),
    ('STDO005', 'BSKP003', 'Studio 1',    80);


-- -------------------------------------------------------
-- Kursi — Studio 1 CGV Grand Indonesia
-- 8 baris (A–H) × 10 kursi = 80 kursi
-- ID: KRSI-{baris}{nomor} contoh: KRSI-A01
-- -------------------------------------------------------
DO $$
DECLARE
    v_rows   TEXT[] := ARRAY['A','B','C','D','E','F','G','H'];
    v_row    TEXT;
    v_num    INT;
    v_id     TEXT;
BEGIN
    FOREACH v_row IN ARRAY v_rows LOOP
        FOR v_num IN 1..10 LOOP
            v_id := 'KRSI-' || v_row || LPAD(v_num::TEXT, 2, '0');
            INSERT INTO kursi (id, id_studio, label_baris, nomor_kursi, kode_kursi)
            VALUES (v_id, 'STDO001', v_row, v_num, v_row || v_num);
        END LOOP;
    END LOOP;
END;
$$;


-- -------------------------------------------------------
-- Film (5 data, url_poster dari poster publik TMDB)
-- -------------------------------------------------------
INSERT INTO film (id, judul, keterangan, durasi_menit, genre, rating, url_poster, tanggal_rilis, tanggal_berakhir) VALUES
    ('FILM001',
     'Avengers: Secret Wars',
     'Para Avenger menghadapi ancaman multisemesta terbesar dalam sejarah Marvel. Ketika realitas mulai runtuh, sekutu lama dan musuh bebuyutan harus bersatu.',
     165, 'Action, Sci-Fi', '13+',
     'https://image.tmdb.org/t/p/w500/1E5baAaEse26fej7uHcjOgEE2t2.jpg',
     '2026-12-01', '2027-02-28'),

    ('FILM002',
     'Dune: Messiah',
     'Paul Atreides menghadapi konsekuensi dari pilihannya sebagai pemimpin Fremen, sementara kekuatan gelap bersekongkol untuk menjatuhkannya.',
     155, 'Sci-Fi, Drama', '13+',
     'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
     '2026-11-20', '2027-01-31'),

    ('FILM003',
     'Laskar Pelangi 2',
     'Dua puluh tahun kemudian, Ikal dan kawan-kawan kembali ke Belitung untuk menemukan kembali semangat masa kecil mereka yang hampir padam.',
     125, 'Drama', 'SU',
     'https://image.tmdb.org/t/p/w500/7IiTTgloJzvGI1TAYymCfbfl3vT.jpg',
     '2026-12-10', '2027-01-15'),

    ('FILM004',
     'Mission: Impossible — The Final Reckoning',
     'Ethan Hunt dalam misi terakhirnya: menghancurkan kecerdasan buatan rogue yang mampu mengendalikan sistem senjata nuklir seluruh dunia.',
     163, 'Action, Thriller', '13+',
     'https://image.tmdb.org/t/p/w500/z53D72EAOxGRqdr7KXXWp9dJiDe.jpg',
     '2026-12-15', '2027-02-15'),

    ('FILM005',
     'KKN di Desa Penari: Origins',
     'Kisah asal-usul kutukan Desa Penari sebelum kejadian yang menimpa Nur dan kawan-kawan—mengungkap rahasia tua yang lebih kelam dari yang diduga.',
     115, 'Horror, Mystery', '17+',
     'https://image.tmdb.org/t/p/w500/nkayOAUBUu4mMvyNf9iHSUiPjF1.jpg',
     '2026-12-20', '2027-01-20');


-- -------------------------------------------------------
-- Pengguna Admin (3 data)
-- Password asli tercatat di SEED_CREDENTIALS.md
-- Hash dibuat dengan Argon2id: m=65536, t=3, p=4
-- -------------------------------------------------------
INSERT INTO pengguna_admin (id, id_bioskop, nama, email, password_hash, role) VALUES
    -- superadmin@bioskop.id | password: SuperAdmin123!
    ('ADMN001', NULL,
     'Super Admin',
     'superadmin@bioskop.id',
     '$argon2id$v=19$m=65536,t=3,p=4$dV6halXDu6pg2jrrSyjeXg$yFvDDTUedrQI7PgISlIiKcWIpp3hppJLHEM2j2s6N0s',
     'superadmin'),

    -- admin.cgvgrand@bioskop.id | password: Admin123!
    ('ADMN002', 'BSKP001',
     'Admin CGV Grand Indonesia',
     'admin.cgvgrand@bioskop.id',
     '$argon2id$v=19$m=65536,t=3,p=4$98U3LlKSvNbCJ+hV6lqvzQ$1zjiwhkNbm23/Cp4Sg/PjyYHI9UixoR0BApVHZgK4So',
     'bioskop_admin'),

    -- staff.cgvgrand@bioskop.id | password: Staff123!
    ('ADMN003', 'BSKP001',
     'Staff CGV Grand Indonesia',
     'staff.cgvgrand@bioskop.id',
     '$argon2id$v=19$m=65536,t=3,p=4$+JG+4AUhBZaAwJJ3n+ge8Q$bTzrVNpuQvy1wNYpGs9dnwJikJilmFc9rnsTxyAkyAY',
     'staff');


-- -------------------------------------------------------
-- Pengguna (5 data)
-- Password asli tercatat di SEED_CREDENTIALS.md
-- Semua menggunakan password: User123!
-- Hash dibuat dengan Argon2id: m=65536, t=3, p=4
-- -------------------------------------------------------
INSERT INTO pengguna (id, nama, email, password_hash, telepon, status) VALUES
    ('PNGG001', 'Budi Santoso',   'budi@example.com',
     '$argon2id$v=19$m=65536,t=3,p=4$IQSZBWN/GASTNCDsXYWztQ$dvxDEMMV98xG0QmX958Im3KxjHX8xNSteSKDPG8Ltsk',
     '081234567890', TRUE),

    ('PNGG002', 'Siti Rahayu',    'siti@example.com',
     '$argon2id$v=19$m=65536,t=3,p=4$rEWzed/h+l10+lE9lOSeRQ$Xwq5+bmY5DzIxElw58GOCtOxjl/iIjegD9WUJWXt+7w',
     '082345678901', TRUE),

    ('PNGG003', 'Andi Wijaya',    'andi@example.com',
     '$argon2id$v=19$m=65536,t=3,p=4$ccraduUl4I0ctnq2gtc3UA$U7A8zGN3Q1KNNdtlXykhch0/IQaVL+rOFSlDay5ey0I',
     '083456789012', TRUE),

    ('PNGG004', 'Dewi Lestari',   'dewi@example.com',
     '$argon2id$v=19$m=65536,t=3,p=4$S02/QsLX0ia5p/byIFMfOw$MepKY5nlG9JBEC8NTXPKFSeBHg2Ti8wVCmn42T8vNuc',
     '084567890123', TRUE),

    ('PNGG005', 'Reza Firmansyah','reza@example.com',
     '$argon2id$v=19$m=65536,t=3,p=4$JqnJhTn4ZO2gCtncH/PHIw$2VfS1CbZ0uxtpNo5Eh5rxLQSj/yOPGDjLBKbISqAEzo',
     '085678901234', FALSE);


-- -------------------------------------------------------
-- Jadwal Tayang (5 data)
-- -------------------------------------------------------
INSERT INTO jadwal_tayang (id, id_bioskop, id_studio, id_film, tanggal_tayang, waktu_mulai, harga_tiket, status) VALUES
    ('JDWL001', 'BSKP001', 'STDO001', 'FILM001', '2026-12-30', '10:00:00', 65000.00, 'aktif'),
    ('JDWL002', 'BSKP001', 'STDO001', 'FILM001', '2026-12-30', '13:00:00', 65000.00, 'aktif'),
    ('JDWL003', 'BSKP001', 'STDO002', 'FILM002', '2026-12-30', '14:30:00', 70000.00, 'aktif'),
    ('JDWL004', 'BSKP001', 'STDO003', 'FILM004', '2026-12-30', '19:00:00', 85000.00, 'aktif'),
    ('JDWL005', 'BSKP001', 'STDO001', 'FILM003', '2026-12-31', '11:00:00', 55000.00, 'aktif');


-- -------------------------------------------------------
-- Jadwal Kursi — generate otomatis dari kursi Studio 1
-- untuk jadwal JDWL001 dan JDWL002
-- -------------------------------------------------------
INSERT INTO jadwal_kursi (id, id_jadwal_tayang, id_kursi, status)
SELECT
    'JK001-' || LPAD(ROW_NUMBER() OVER ()::TEXT, 3, '0'),
    'JDWL001',
    id,
    'tersedia'
FROM kursi
WHERE id_studio = 'STDO001'
  AND status = TRUE;

INSERT INTO jadwal_kursi (id, id_jadwal_tayang, id_kursi, status)
SELECT
    'JK002-' || LPAD(ROW_NUMBER() OVER ()::TEXT, 3, '0'),
    'JDWL002',
    id,
    'tersedia'
FROM kursi
WHERE id_studio = 'STDO001'
  AND status = TRUE;


-- =============================================================
-- VERIFY
-- =============================================================
DO $$
DECLARE
    tbl_count INT;
BEGIN
    SELECT COUNT(*) INTO tbl_count
    FROM information_schema.tables
    WHERE table_schema = 'public'
      AND table_type   = 'BASE TABLE'
      AND table_name   IN (
          'kota', 'bioskop', 'studio', 'kursi', 'film',
          'pengguna', 'pengguna_admin',
          'jadwal_tayang', 'jadwal_kursi',
          'booking', 'booking_kursi', 'pembayaran',
          'tiket', 'pengembalian_dana', 'riwayat_pembatalan_jadwal'
      );

    RAISE NOTICE '==============================================';
    RAISE NOTICE 'Import selesai. Tabel terdeteksi: % / 15', tbl_count;
    RAISE NOTICE '==============================================';
END;
$$;
