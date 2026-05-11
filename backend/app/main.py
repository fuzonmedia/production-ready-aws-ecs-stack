import os
from fastapi import FastAPI

app = FastAPI(title=os.getenv("APP_NAME", "Dummy Showcase API"))


@app.get("/")
def root() -> dict[str, str]:
    return {"message": "Hello from the dummy showcase API"}


@app.get("/health/")
def health() -> dict[str, str]:
    return {"status": "ok"}
