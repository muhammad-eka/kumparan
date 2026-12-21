USE kumparan_source;
GO

DECLARE @now DATETIME2(3) = SYSUTCDATETIME();

IF NOT EXISTS (SELECT 1 FROM dbo.articles WHERE id = 1000001)
    INSERT INTO dbo.articles (id, title, content, published_at, author_id, created_at, updated_at, deleted_at)
    VALUES (1000001, N'[News] Breaking article between hourly runs #1000001', N'New article inserted between Run 1 and Run 2.', @now, 101, @now, @now, NULL);

UPDATE dbo.articles
SET title = CONCAT(title, N' [Updated]'),
    content = CONCAT(content, N' [Editorial revision]'),
    updated_at = @now
WHERE id = 42
  AND title NOT LIKE N'%[[]Updated]';

UPDATE dbo.articles
SET deleted_at = @now,
    updated_at = @now
WHERE id = 99
  AND deleted_at IS NULL;

DELETE FROM dbo.articles
WHERE id = 150;
GO
