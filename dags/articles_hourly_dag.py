from datetime import datetime, timedelta

from airflow.decorators import dag, task
from dlt.helpers.airflow_helper import DEFAULT_RETRY_BACKOFF, PipelineTasksGroup

from elt.extract_load import get_pipeline, kumparan_source
from elt.transform import run_transform
from elt.validate import run_validate


@dag(
    dag_id="articles_hourly_elt",
    start_date=datetime(2026, 12, 1),
    schedule="@hourly",
    catchup=False,
    max_active_runs=1,
    default_args={"retries": 2, "retry_delay": timedelta(minutes=2)},
    tags=["kumparan", "dlt", "elt"],
)
def articles_hourly_elt():
    with PipelineTasksGroup("extract_load", retry_policy=DEFAULT_RETRY_BACKOFF) as el_tasks:
        el_tasks.add_run(get_pipeline(), kumparan_source(), decompose="serialize")

    el_tasks >> task(run_transform, task_id="transform")() >> task(run_validate, task_id="validate")()


articles_hourly_elt()
