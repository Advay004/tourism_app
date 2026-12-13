from __future__ import annotations

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text

from . import models  # noqa: F401  (register all tables on Base.metadata)
from .config import settings
from .database import Base, SessionLocal, engine
from .routers import actions, admin, applications, audit, auth, byelaws, content, finance, meetings, reports, safety
from .seed import seed_database

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(name)s: %(message)s",
)
logger = logging.getLogger("cherai.api")


@asynccontextmanager
async def lifespan(app: FastAPI):
    if settings.auto_create_tables:
        Base.metadata.create_all(bind=engine)
        logger.info("Database tables ensured.")

    if settings.seed_on_startup:
        with SessionLocal() as db:
            inserted = seed_database(db)
        if inserted:
            logger.info("Demo data seeded.")
        else:
            logger.info("Demo data already present; skipping seed.")

    if settings.expose_otp_in_response:
        logger.warning(
            "EXPOSE_OTP_IN_RESPONSE is enabled. OTPs are returned in API "
            "responses and must never be exposed in production."
        )

    yield


app = FastAPI(
    title=settings.app_name,
    version="1.0.0",
    description=(
        "Backend for the Cherai Tourism Connect Flutter application: "
        "OTP/device authentication, content, and member actions."
    ),
    lifespan=lifespan,
)

import os
os.makedirs("/tmp/cherai_uploads", exist_ok=True)
app.mount("/uploads", StaticFiles(directory="/tmp/cherai_uploads"), name="uploads")

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origin_list,
    allow_credentials=settings.cors_origin_list != ["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(content.router)
app.include_router(actions.router)
app.include_router(admin.router)
app.include_router(finance.router)
app.include_router(meetings.router)
app.include_router(applications.router)
app.include_router(safety.router)
app.include_router(byelaws.router)
app.include_router(audit.router)
app.include_router(reports.router)


@app.get("/", tags=["meta"])
def root() -> dict:
    return {
        "name": settings.app_name,
        "version": "1.0.0",
        "docs": "/docs",
        "health": "/health",
    }


@app.get("/health", tags=["meta"], response_model=None)
def health():
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
    except Exception:
        logger.exception("Database health check failed.")
        return JSONResponse(
            status_code=503,
            content={"status": "degraded", "database": "unavailable"},
        )
    return {"status": "ok", "database": "ok"}
