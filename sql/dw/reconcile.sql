SET NOCOUNT ON;
DROP TABLE IF EXISTS #reconcile;

WITH src AS (
    SELECT COUNT_BIG(*) AS total, SUM(IIF(deleted_at IS NULL, 1, 0)) AS active, SUM(IIF(deleted_at IS NOT NULL, 1, 0)) AS soft_deleted
    FROM kumparan_source.dbo.articles
),
dw AS (
    SELECT
        SUM(IIF(is_hard_deleted = 0, 1, 0)) AS total,
        SUM(IIF(is_hard_deleted = 0 AND is_deleted = 0, 1, 0)) AS active,
        SUM(IIF(is_hard_deleted = 0 AND is_deleted = 1, 1, 0)) AS soft_deleted,
        SUM(is_hard_deleted) AS hard_deleted,
        COUNT_BIG(*) - COUNT_BIG(DISTINCT id) AS duplicate_ids
    FROM kumparan_dw.mart.v_articles
)
SELECT
    src.total AS source_total, dw.total AS dw_non_hard_deleted,
    src.active AS source_active, dw.active AS dw_active,
    src.soft_deleted AS source_soft_deleted, dw.soft_deleted AS dw_soft_deleted,
    dw.hard_deleted AS dw_hard_deleted, dw.duplicate_ids
INTO #reconcile
FROM src CROSS JOIN dw;

SELECT * FROM #reconcile;

IF EXISTS (
    SELECT 1 FROM #reconcile
    WHERE duplicate_ids <> 0 OR source_total <> dw_non_hard_deleted OR source_active <> dw_active OR source_soft_deleted <> dw_soft_deleted
)
    THROW 51000, 'Reconciliation mismatch detected.', 1;
GO
