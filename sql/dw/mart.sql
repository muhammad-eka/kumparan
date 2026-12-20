USE kumparan_dw;
GO

CREATE OR ALTER VIEW mart.v_active_articles AS
SELECT * FROM mart.v_articles WHERE is_deleted = 0 AND is_hard_deleted = 0;
GO

CREATE OR ALTER VIEW mart.v_daily_article_metrics AS
SELECT
    published_date,
    COUNT_BIG(*) AS total_articles,
    SUM(IIF(is_deleted = 0 AND is_hard_deleted = 0, 1, 0)) AS active_articles,
    SUM(IIF(is_edited = 1 AND is_hard_deleted = 0, 1, 0)) AS edited_articles,
    SUM(IIF(is_deleted = 1 AND is_hard_deleted = 0, 1, 0)) AS soft_deleted_articles,
    SUM(IIF(is_hard_deleted = 1, 1, 0)) AS hard_deleted_articles,
    CAST(AVG(CAST(content_length AS FLOAT)) AS DECIMAL(10, 2)) AS avg_content_length
FROM mart.v_articles
GROUP BY published_date;
GO
