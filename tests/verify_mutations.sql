SET NOCOUNT ON;

SELECT
    id,
    LEFT(title, 65) AS title_preview,
    published_at,
    updated_at,
    deleted_at,
    is_edited,
    is_deleted,
    is_hard_deleted,
    hard_deleted_at
FROM kumparan_dw.mart.v_articles
WHERE id IN (42, 99, 150, 1000001)
ORDER BY id;
