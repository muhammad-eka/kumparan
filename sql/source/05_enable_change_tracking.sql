IF NOT EXISTS (SELECT 1 FROM sys.change_tracking_databases WHERE database_id = DB_ID('kumparan_source'))
    ALTER DATABASE kumparan_source SET CHANGE_TRACKING = ON (CHANGE_RETENTION = 7 DAYS, AUTO_CLEANUP = ON);
GO

USE kumparan_source;
GO

IF NOT EXISTS (SELECT 1 FROM sys.change_tracking_tables WHERE object_id = OBJECT_ID('dbo.articles'))
    ALTER TABLE dbo.articles ENABLE CHANGE_TRACKING;
GO

CREATE OR ALTER VIEW dbo.v_article_hard_deletes AS
SELECT ct.id, ct.SYS_CHANGE_VERSION AS ct_version, SYSUTCDATETIME() AS detected_at
FROM CHANGETABLE(CHANGES dbo.articles, 0) AS ct
WHERE ct.SYS_CHANGE_OPERATION = 'D';
GO
