USE kumparan_dw;
GO

IF INDEXPROPERTY(OBJECT_ID('raw.articles'), 'ux_raw_articles_id', 'IndexId') IS NULL
    CREATE UNIQUE NONCLUSTERED INDEX ux_raw_articles_id ON raw.articles (id);

IF INDEXPROPERTY(OBJECT_ID('raw.articles'), 'ncci_raw_articles_analytics', 'IndexId') IS NULL
    CREATE NONCLUSTERED COLUMNSTORE INDEX ncci_raw_articles_analytics
        ON raw.articles (id, published_at, author_id, created_at, updated_at, deleted_at);
GO

CREATE OR ALTER VIEW mart.v_articles AS
SELECT
    a.id,
    a.title,
    a.content,
    a.published_at,
    CAST(a.published_at AS DATE) AS published_date,
    a.author_id,
    a.created_at,
    a.updated_at,
    a.deleted_at,
    IIF(a.deleted_at IS NOT NULL, 1, 0) AS is_deleted,
    IIF(a.updated_at > a.created_at AND a.deleted_at IS NULL, 1, 0) AS is_edited,
    IIF(hd.id IS NOT NULL AND hd.detected_at >= a.updated_at, 1, 0) AS is_hard_deleted,
    IIF(hd.id IS NOT NULL AND hd.detected_at >= a.updated_at, hd.detected_at, NULL) AS hard_deleted_at,
    LEN(a.content) AS content_length,
    DATEDIFF(MINUTE, a.created_at, a.published_at) AS publish_lead_minutes
FROM raw.articles a
LEFT JOIN raw.article_hard_deletes hd ON hd.id = a.id;
GO
