USE kumparan_source;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ResetExisting BIT = 0;

DECLARE @TotalRows    BIGINT       = 1000000;
DECLARE @BatchSize    BIGINT       = 200000;
DECLARE @StartUtc     DATETIME2(3) = CAST('2016-01-01T00:00:00.000' AS DATETIME2(3));
DECLARE @EndUtc       DATETIME2(3) = DATEADD(HOUR, -2, SYSUTCDATETIME());
DECLARE @ExistingRows BIGINT       = 0;
DECLARE @BatchStart   BIGINT       = 1;
DECLARE @BatchEnd     BIGINT;
DECLARE @CurrentSize  BIGINT;
DECLARE @TotalSpanSec BIGINT;
DECLARE @Msg          NVARCHAR(400);
DECLARE @StartClock   DATETIME2(3) = SYSUTCDATETIME();


SET @EndUtc = DATEADD(MILLISECOND, -DATEPART(MILLISECOND, @EndUtc), @EndUtc);
SET @TotalSpanSec = DATEDIFF_BIG(SECOND, @StartUtc, @EndUtc);

IF OBJECT_ID(N'dbo.articles', N'U') IS NULL
BEGIN
    THROW 50001, 'Tabel dbo.articles belum ada. Jalankan 01_create_articles_table.sql terlebih dahulu.', 1;
END;

SELECT @ExistingRows = COUNT_BIG(*) FROM dbo.articles;

IF @ExistingRows > 0 AND @ResetExisting = 0
BEGIN
    SET @Msg = N'Tabel [dbo].[articles] sudah berisi ' + CAST(@ExistingRows AS NVARCHAR(30))
             + N' baris. Seeding dilewati (set @ResetExisting = 1 untuk reset eksplisit).';
    PRINT @Msg;
    RETURN;
END;

IF @ExistingRows > 0 AND @ResetExisting = 1
BEGIN
    TRUNCATE TABLE dbo.articles;
    SET @Msg = N'Reset eksplisit aktif: ' + CAST(@ExistingRows AS NVARCHAR(30))
             + N' baris lama pada [dbo].[articles] telah dihapus dengan TRUNCATE TABLE.';
    RAISERROR(@Msg, 0, 1) WITH NOWAIT;
END;

SET @Msg = N'Memulai seeding ' + CAST(@TotalRows AS NVARCHAR(30))
         + N' baris (batch ' + CAST(@BatchSize AS NVARCHAR(30))
         + N'), rentang published_at UTC: ' + CONVERT(NVARCHAR(23), @StartUtc, 121)
         + N' s/d ' + CONVERT(NVARCHAR(23), @EndUtc, 121);
RAISERROR(@Msg, 0, 1) WITH NOWAIT;

BEGIN TRY
    WHILE @BatchStart <= @TotalRows
    BEGIN
        SET @CurrentSize = CASE
            WHEN @BatchStart + @BatchSize - 1 > @TotalRows THEN @TotalRows - @BatchStart + 1
            ELSE @BatchSize
        END;
        SET @BatchEnd = @BatchStart + @CurrentSize - 1;

        BEGIN TRANSACTION;

        ;WITH
            E1(N) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) AS T(N)),
            E2(N) AS (SELECT 1 FROM E1 AS A CROSS JOIN E1 AS B),
            E4(N) AS (SELECT 1 FROM E2 AS A CROSS JOIN E2 AS B),
            E6(N) AS (SELECT 1 FROM E4 AS A CROSS JOIN E2 AS B),
            Tally AS
            (
                SELECT TOP (@CurrentSize)
                    CAST(@BatchStart + ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS BIGINT) AS id
                FROM E6
            ),
            BaseCalc AS
            (
                SELECT
                    t.id,
                    CAST((t.id * 37 + 13) % 100 AS INT) AS status_bucket,
                    CAST((t.id * 3 + 1) % 5 AS INT) AS category_id,
                    CAST((t.id * 7 + 2) % 5 AS INT) AS topic_id,
                    CAST(1 + ((t.id * 7919 + 101) % 5000) AS INT) AS author_id,
                    ((t.id - 1) * @TotalSpanSec) / (@TotalRows - 1) AS base_sec,
                    CASE
                        WHEN t.id IN (1, @TotalRows) THEN CAST(0 AS BIGINT)
                        ELSE ((t.id * 1103515245 + 12345) % 86401) - 43200
                    END AS jitter_sec,
                    CAST(300 + ((t.id * 104729 + 17) % 6901) AS INT) AS created_offset_sec,
                    CAST(3600 + ((t.id * 1299709 + 31) % 2588401) AS INT) AS edit_offset_sec,
                    CAST(3600 + ((t.id * 15485863 + 53) % 15548401) AS INT) AS delete_offset_sec
                FROM Tally AS t
            ),
            ClampedTime AS
            (
                SELECT
                    b.*,
                    CASE
                        WHEN b.base_sec + b.jitter_sec < 0 THEN CAST(0 AS BIGINT)
                        WHEN b.base_sec + b.jitter_sec > @TotalSpanSec THEN @TotalSpanSec
                        ELSE b.base_sec + b.jitter_sec
                    END AS clamped_sec
                FROM BaseCalc AS b
            ),
            RawTimestamps AS
            (
                SELECT
                    c.*,
                    DATEADD(
                        MILLISECOND,
                        CASE
                            WHEN c.id IN (1, @TotalRows) OR c.clamped_sec >= @TotalSpanSec THEN 0
                            ELSE CAST((c.id * 733) % 1000 AS INT)
                        END,
                        DATEADD(SECOND, CAST(c.clamped_sec AS INT), @StartUtc)
                    ) AS raw_published_at
                FROM ClampedTime AS c
            ),
            ResolvedTimestamps AS
            (
                SELECT
                    r.id,
                    r.status_bucket,
                    r.category_id,
                    r.topic_id,
                    r.author_id,
                    r.created_offset_sec,
                    CASE
                        WHEN r.status_bucket < 80 THEN r.raw_published_at
                        WHEN r.status_bucket < 95 THEN
                            CASE
                                WHEN DATEADD(SECOND, r.edit_offset_sec, r.raw_published_at) > @EndUtc
                                    THEN DATEADD(SECOND, -r.edit_offset_sec, r.raw_published_at)
                                ELSE r.raw_published_at
                            END
                        ELSE
                            CASE
                                WHEN DATEADD(SECOND, r.delete_offset_sec, r.raw_published_at) > @EndUtc
                                    THEN DATEADD(SECOND, -r.delete_offset_sec, r.raw_published_at)
                                ELSE r.raw_published_at
                            END
                    END AS published_at,
                    CASE
                        WHEN r.status_bucket < 80 THEN CAST(NULL AS DATETIME2(3))
                        WHEN r.status_bucket < 95 THEN
                            CASE
                                WHEN DATEADD(SECOND, r.edit_offset_sec, r.raw_published_at) > @EndUtc
                                    THEN r.raw_published_at
                                ELSE DATEADD(SECOND, r.edit_offset_sec, r.raw_published_at)
                            END
                        ELSE
                            CASE
                                WHEN DATEADD(SECOND, r.delete_offset_sec, r.raw_published_at) > @EndUtc
                                    THEN r.raw_published_at
                                ELSE DATEADD(SECOND, r.delete_offset_sec, r.raw_published_at)
                            END
                    END AS event_updated_at,
                    CASE
                        WHEN r.status_bucket < 95 THEN CAST(NULL AS DATETIME2(3))
                        WHEN DATEADD(SECOND, r.delete_offset_sec, r.raw_published_at) > @EndUtc
                            THEN r.raw_published_at
                        ELSE DATEADD(SECOND, r.delete_offset_sec, r.raw_published_at)
                    END AS deleted_at
                FROM RawTimestamps AS r
            )
        INSERT INTO dbo.articles WITH (TABLOCK)
        (
            id,
            title,
            content,
            published_at,
            author_id,
            created_at,
            updated_at,
            deleted_at
        )
        SELECT
            x.id,
            CAST(
                CASE x.category_id
                    WHEN 0 THEN N'[News] ' + CASE x.topic_id
                        WHEN 0 THEN N'Kebijakan publik terbaru dan dampaknya bagi daerah'
                        WHEN 1 THEN N'Pembaruan layanan transportasi lintas kota'
                        WHEN 2 THEN N'Laporan cuaca ekstrem dan kesiapsiagaan warga'
                        WHEN 3 THEN N'Evaluasi program pendidikan nasional semester ini'
                        ELSE N'Diskusi pakar mengenai tata kelola kota modern'
                    END
                    WHEN 1 THEN N'[Bola] ' + CASE x.topic_id
                        WHEN 0 THEN N'Analisis taktik laga pekan ini di liga utama'
                        WHEN 1 THEN N'Pembaruan bursa transfer dan negosiasi pemain'
                        WHEN 2 THEN N'Evaluasi performa tim nasional jelang turnamen'
                        WHEN 3 THEN N'Sorotan striker muda yang mencuri perhatian'
                        ELSE N'Catatan kebugaran skuad menjelang pertandingan tandang'
                    END
                    WHEN 2 THEN N'[Tekno] ' + CASE x.topic_id
                        WHEN 0 THEN N'Perkembangan arsitektur data dan analitik real-time'
                        WHEN 1 THEN N'Panduan keamanan siber untuk aplikasi modern'
                        WHEN 2 THEN N'Evaluasi adopsi kecerdasan buatan di industri'
                        WHEN 3 THEN N'Pembaruan perangkat keras dan efisiensi daya'
                        ELSE N'Tren migrasi cloud dan optimasi biaya infrastruktur'
                    END
                    WHEN 3 THEN N'[Bisnis] ' + CASE x.topic_id
                        WHEN 0 THEN N'Prospek pertumbuhan sektor ritel kuartal mendatang'
                        WHEN 1 THEN N'Strategi efisiensi operasional pelaku UMKM'
                        WHEN 2 THEN N'Dinamika nilai tukar dan dampaknya pada ekspor'
                        WHEN 3 THEN N'Laporan kinerja emiten konsumen sepanjang tahun'
                        ELSE N'Peluang pendanaan startup di tengah pasar selektif'
                    END
                    ELSE N'[Hiburan] ' + CASE x.topic_id
                        WHEN 0 THEN N'Ulasan film lokal terbaru yang ramai diperbincangkan'
                        WHEN 1 THEN N'Jadwal konser musik dan festival akhir pekan'
                        WHEN 2 THEN N'Cerita di balik produksi serial drama populer'
                        WHEN 3 THEN N'Kolaborasi musisi lintas generasi rilis single baru'
                        ELSE N'Rekomendasi tontonan keluarga untuk libur panjang'
                    END
                END + N' #' + CAST(x.id AS NVARCHAR(20))
                AS NVARCHAR(300)
            ) AS title,
            CAST(
                N'Ringkasan artikel kategori '
                + CASE x.category_id
                    WHEN 0 THEN N'News'
                    WHEN 1 THEN N'Bola'
                    WHEN 2 THEN N'Tekno'
                    WHEN 3 THEN N'Bisnis'
                    ELSE N'Hiburan'
                  END
                + N' oleh author ' + CAST(x.author_id AS NVARCHAR(10))
                + N' (ID ' + CAST(x.id AS NVARCHAR(20)) + N'). '
                + N'Status seed: '
                + CASE
                    WHEN x.status_bucket < 80 THEN N'untouched'
                    WHEN x.status_bucket < 95 THEN N'edited'
                    ELSE N'soft_deleted'
                  END
                + N'. '
                + CASE x.category_id
                    WHEN 0 THEN N'Redaksi merangkum fakta lapangan, tanggapan pemangku kepentingan, serta implikasi kebijakan bagi masyarakat luas.'
                    WHEN 1 THEN N'Liputan mencakup statistik pertandingan, komentar pelatih, serta proyeksi klasemen sementara setelah peluit akhir.'
                    WHEN 2 THEN N'Artikel mengulas arsitektur teknis, tolok ukur performa, serta praktik terbaik implementasi pada skala produksi.'
                    WHEN 3 THEN N'Pembahasan menyoroti indikator makro, sentimen investor, dan strategi adaptasi pelaku usaha dalam menghadapi perubahan pasar.'
                    ELSE N'Tulisan menyajikan ulasan kreatif, respons penonton, dan catatan menarik dari tim produksi terkait karya terbaru.'
                  END
                AS NVARCHAR(MAX)
            ) AS content,
            x.published_at,
            x.author_id,
            DATEADD(SECOND, -x.created_offset_sec, x.published_at) AS created_at,
            CASE
                WHEN x.status_bucket < 80 THEN DATEADD(SECOND, -x.created_offset_sec, x.published_at)
                ELSE x.event_updated_at
            END AS updated_at,
            x.deleted_at
        FROM ResolvedTimestamps AS x;

        COMMIT TRANSACTION;

        SET @Msg = N'Inserted batch ' + CAST(@BatchStart AS NVARCHAR(20))
                 + N' - ' + CAST(@BatchEnd AS NVARCHAR(20))
                 + N' (' + CAST(@CurrentSize AS NVARCHAR(20)) + N' rows) pada '
                 + CAST(DATEDIFF(SECOND, @StartClock, SYSUTCDATETIME()) AS NVARCHAR(10)) + N's';
        RAISERROR(@Msg, 0, 1) WITH NOWAIT;

        SET @BatchStart = @BatchEnd + 1;
    END;

    SET @Msg = N'Seeding selesai dalam '
             + CAST(DATEDIFF(SECOND, @StartClock, SYSUTCDATETIME()) AS NVARCHAR(10)) + N' detik.';
    PRINT @Msg;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO
