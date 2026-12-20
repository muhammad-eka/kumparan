IF NOT EXISTS (SELECT 1 FROM sys.change_tracking_databases WHERE database_id = DB_ID('kumparan_source'))
    ALTER DATABASE kumparan_source
    SET CHANGE_TRACKING = ON (CHANGE_RETENTION = 7 DAYS, AUTO_CLEANUP = ON);
GO

USE kumparan_source;
GO

IF NOT EXISTS (SELECT 1 FROM sys.change_tracking_tables WHERE object_id = OBJECT_ID('dbo.articles'))
    ALTER TABLE dbo.articles
    ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = OFF);
GO

SELECT
    DB_NAME() AS database_name,
    'dbo.articles' AS table_name,
    CHANGE_TRACKING_CURRENT_VERSION() AS current_ct_version;
GO
