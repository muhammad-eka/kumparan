USE kumparan_source;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.articles', N'U') IS NULL
BEGIN
    THROW 50002, 'Tabel dbo.articles belum ada. Jalankan 01_create_articles_table.sql dan 02_seed_articles.sql terlebih dahulu.', 1;
END;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.articles')
      AND name = N'ix_articles_updated_at_id'
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_articles_updated_at_id
        ON dbo.articles (updated_at, id);

    PRINT N'Index [ix_articles_updated_at_id] berhasil dibuat.';
END
ELSE
BEGIN
    PRINT N'Index [ix_articles_updated_at_id] sudah ada; dilewati.';
END;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.articles')
      AND name = N'ix_articles_published_at'
)
BEGIN
    CREATE NONCLUSTERED INDEX ix_articles_published_at
        ON dbo.articles (published_at);

    PRINT N'Index [ix_articles_published_at] berhasil dibuat.';
END
ELSE
BEGIN
    PRINT N'Index [ix_articles_published_at] sudah ada; dilewati.';
END;
GO
