from pathlib import Path
import re

from elt.extract_load import get_pipeline

DW_SQL_DIR = Path(__file__).resolve().parent.parent / "sql" / "dw"


def _batches(sql_file: Path) -> list[str]:
    text = sql_file.read_text(encoding="utf-8")
    return [b.strip() for b in re.split(r"^\s*GO\s*$", text, flags=re.MULTILINE | re.IGNORECASE) if b.strip()]


def run_transform() -> None:
    with get_pipeline().sql_client() as client:
        for name in ("transform.sql", "mart.sql"):
            for batch in _batches(DW_SQL_DIR / name):
                client.execute_sql(batch)
