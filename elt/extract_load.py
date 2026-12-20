from datetime import datetime

import dlt
from dlt.sources.sql_database import sql_table

UPSERT = {"disposition": "merge", "strategy": "upsert"}


def get_pipeline():
    return dlt.pipeline("kumparan_articles", destination="mssql", dataset_name="raw")


@dlt.source(name="kumparan_articles", section="sql_database")
def kumparan_source(start=datetime(2015, 1, 1), end=None, lag=300):
    yield sql_table(
        table="articles",
        incremental=dlt.sources.incremental(
            "updated_at", initial_value=start, end_value=end, lag=None if end else lag, row_order="asc"
        ),
        write_disposition=UPSERT,
        primary_key="id",
    )
    if end is None:
        yield sql_table(
            table="v_article_hard_deletes",
            incremental=dlt.sources.incremental("ct_version", initial_value=0),
            write_disposition=UPSERT,
            primary_key="id",
        ).with_name("article_hard_deletes")


def run_hourly():
    return get_pipeline().run(kumparan_source())


def run_rerun(start: datetime, end: datetime):
    return get_pipeline().run(kumparan_source(start=start, end=end, lag=None))


def run_backfill(start_year: int = 2015, end_year: int | None = None):
    end_year = end_year or datetime.now().year
    p = get_pipeline()
    for y in range(start_year, end_year):
        p.run(kumparan_source(datetime(y, 1, 1), datetime(y + 1, 1, 1)))
    return p.run(kumparan_source(datetime(end_year, 1, 1), lag=0))
