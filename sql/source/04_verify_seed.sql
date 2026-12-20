USE kumparan_source;
GO

SET NOCOUNT ON;

DECLARE @CutoffUtc DATETIME2(3) = DATEADD(HOUR, -2, SYSUTCDATETIME());
DECLARE @NowUtc    DATETIME2(3) = SYSUTCDATETIME();

PRINT N'=== 1. Ringkasan Total Baris & ID ===';
SELECT
    COUNT_BIG(*) AS total_rows,
    MIN(id)      AS min_id,
    MAX(id)      AS max_id
FROM dbo.articles;

PRINT N'=== 2a. Rentang Waktu (UTC) ===';
SELECT
    MIN(published_at) AS min_published_at,
    MAX(published_at) AS max_published_at,
    MIN(created_at)   AS min_created_at,
    MAX(updated_at)   AS max_updated_at,
    MAX(deleted_at)   AS max_deleted_at,
    @CutoffUtc        AS check_cutoff_utc,
    @NowUtc           AS check_now_utc
FROM dbo.articles;

PRINT N'=== 2b. Distribusi Artikel per Tahun (published_at) ===';
SELECT
    YEAR(published_at) AS publish_year,
    COUNT_BIG(*)       AS article_count,
    CAST(COUNT_BIG(*) * 100.0 / NULLIF(SUM(COUNT_BIG(*)) OVER (), 0) AS DECIMAL(6, 2)) AS pct
FROM dbo.articles
GROUP BY YEAR(published_at)
ORDER BY publish_year;

PRINT N'=== 3. Distribusi Status Artikel ===';
WITH StatusRows AS
(
    SELECT
        CASE
            WHEN deleted_at IS NOT NULL THEN N'soft_deleted'
            WHEN updated_at = created_at THEN N'untouched'
            ELSE N'edited'
        END AS status_category
    FROM dbo.articles
)
SELECT
    status_category,
    COUNT_BIG(*) AS row_count,
    CAST(COUNT_BIG(*) * 100.0 / NULLIF(SUM(COUNT_BIG(*)) OVER (), 0) AS DECIMAL(6, 2)) AS pct
FROM StatusRows
GROUP BY status_category
ORDER BY row_count DESC;

PRINT N'=== 3b. Ringkasan Author & Kategori ===';
SELECT
    COUNT(DISTINCT author_id) AS distinct_authors,
    MIN(author_id)            AS min_author_id,
    MAX(author_id)            AS max_author_id
FROM dbo.articles;

SELECT
    LEFT(title, CHARINDEX(N']', title)) AS category_tag,
    COUNT_BIG(*)                        AS row_count
FROM dbo.articles
GROUP BY LEFT(title, CHARINDEX(N']', title))
ORDER BY category_tag;

PRINT N'=== 4. Validasi Integritas Data (semua harus 0) ===';
SELECT
    SUM(CASE WHEN updated_at < created_at THEN 1 ELSE 0 END) AS updated_before_created,
    SUM(CASE WHEN updated_at > @NowUtc THEN 1 ELSE 0 END) AS updated_in_future,
    SUM(CASE WHEN updated_at > @CutoffUtc THEN 1 ELSE 0 END) AS updated_above_cutoff,
    SUM(CASE WHEN deleted_at IS NOT NULL AND deleted_at > @CutoffUtc THEN 1 ELSE 0 END) AS deleted_above_cutoff,
    SUM(CASE WHEN deleted_at IS NOT NULL AND updated_at <> deleted_at THEN 1 ELSE 0 END) AS soft_deleted_mismatch,
    SUM(CASE WHEN deleted_at IS NOT NULL AND deleted_at <= published_at THEN 1 ELSE 0 END) AS soft_deleted_before_publish,
    SUM(CASE WHEN DATEDIFF(SECOND, created_at, published_at) NOT BETWEEN 300 AND 7200 THEN 1 ELSE 0 END) AS created_offset_out_of_range,
    SUM(CASE WHEN deleted_at IS NULL AND updated_at > created_at AND DATEDIFF(SECOND, published_at, updated_at) NOT BETWEEN 3600 AND 2592000 THEN 1 ELSE 0 END) AS edited_offset_out_of_range
FROM dbo.articles;

PRINT N'=== 5. Daftar Index pada dbo.articles ===';
SELECT
    i.name      AS index_name,
    i.type_desc AS index_type,
    STRING_AGG(c.name, N', ') WITHIN GROUP (ORDER BY ic.key_ordinal) AS key_columns
FROM sys.indexes AS i
INNER JOIN sys.index_columns AS ic
    ON ic.object_id = i.object_id
   AND ic.index_id = i.index_id
   AND ic.is_included_column = 0
INNER JOIN sys.columns AS c
    ON c.object_id = ic.object_id
   AND c.column_id = ic.column_id
WHERE i.object_id = OBJECT_ID(N'dbo.articles')
  AND i.type > 0
GROUP BY i.index_id, i.name, i.type_desc
ORDER BY i.index_id;
GO
