IF DB_ID('kumparan_dw') IS NULL
    CREATE DATABASE kumparan_dw;
GO

USE kumparan_dw;
GO

IF SCHEMA_ID('raw') IS NULL  EXEC('CREATE SCHEMA raw');
IF SCHEMA_ID('mart') IS NULL EXEC('CREATE SCHEMA mart');
GO
