SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

IF DB_ID(N'kumparan_source') IS NULL
BEGIN
    CREATE DATABASE kumparan_source;
    PRINT N'Database [kumparan_source] berhasil dibuat.';
END
ELSE
BEGIN
    PRINT N'Database [kumparan_source] sudah ada.';
END;
GO

USE kumparan_source;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.articles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.articles
    (
        id           BIGINT         NOT NULL CONSTRAINT PK_articles PRIMARY KEY CLUSTERED,
        title        NVARCHAR(300)  NOT NULL,
        content      NVARCHAR(MAX)  NOT NULL,
        published_at DATETIME2(3)   NOT NULL,
        author_id    INT            NOT NULL,
        created_at   DATETIME2(3)   NOT NULL,
        updated_at   DATETIME2(3)   NOT NULL,
        deleted_at   DATETIME2(3)   NULL
    );

    PRINT N'Tabel [dbo].[articles] berhasil dibuat.';
END
ELSE
BEGIN
    PRINT N'Tabel [dbo].[articles] sudah ada; melewati pembuatan tabel.';
END;
GO
