from pathlib import Path

from elt.extract_load import get_pipeline

RECONCILE_SQL = Path(__file__).resolve().parent.parent / "sql" / "dw" / "reconcile.sql"


def run_validate() -> dict[str, int]:
    sql = RECONCILE_SQL.read_text(encoding="utf-8")
    with get_pipeline().sql_client() as client, client.execute_query(sql) as cur:
        raw = getattr(cur, "native_cursor", cur)
        cols = [c[0] for c in raw.description]
        row = raw.fetchone()
        while raw.nextset():
            pass
    metrics = {k: int(v) for k, v in zip(cols, row)}
    print(metrics)
    return metrics
