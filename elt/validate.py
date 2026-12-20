from elt.extract_load import pipeline
from elt.transform import DW_SQL_DIR, _batches


def run_validate() -> dict[str, int]:
    sql = _batches(DW_SQL_DIR / "reconcile.sql")[0]
    with pipeline.sql_client() as client:
        cur = client.native_connection.cursor()
        try:
            cur.execute(sql)
            cols = [c[0] for c in cur.description]
            row = cur.fetchone()
            while cur.nextset():
                pass
        finally:
            cur.close()
    metrics = {k: int(v) for k, v in zip(cols, row)}
    print(metrics)
    return metrics
