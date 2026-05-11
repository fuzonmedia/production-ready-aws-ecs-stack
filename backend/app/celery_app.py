import os
from celery import Celery

celery_app = Celery(
    "showcase_worker",
    broker=os.getenv("REDIS_URL", "redis://localhost:6379/0"),
    backend=os.getenv("REDIS_URL", "redis://localhost:6379/0"),
)

celery_app.conf.task_routes = {"app.tasks.ping": {"queue": "default"}}
