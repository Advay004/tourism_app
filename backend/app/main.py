from __future__ import annotations

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import inspect, text

from . import models  # noqa: F401  (register all tables on Base.metadata)
from .config import settings
from .database import Base, SessionLocal, engine
from .routers import actions, admin, applications, audit, auth, byelaws, content, meetings, reports, safety
from .seed import seed_database

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(name)s: %(message)s",
)
logger = logging.getLogger("cherai.api")


def _ensure_meeting_detail_columns() -> None:
    """Add meeting detail fields to databases created by earlier app versions."""
    columns = {
        column["name"] for column in inspect(engine).get_columns("meetings")
    }
    additions = {
        "meeting_mode": "VARCHAR(20) NOT NULL DEFAULT 'offline'",
        "meeting_link": "VARCHAR(500)",
        "duration_minutes": "INTEGER NOT NULL DEFAULT 60",
    }
    with engine.begin() as connection:
        for name, definition in additions.items():
            if name not in columns:
                connection.execute(
                    text(f"ALTER TABLE meetings ADD COLUMN {name} {definition}")
                )


def _ensure_property_review_columns() -> None:
    """Keep existing property rows visible while enabling approval workflow."""
    columns = {
        column["name"] for column in inspect(engine).get_columns("properties")
    }
    additions = {
        "approval_status": "VARCHAR(20) NOT NULL DEFAULT 'approved'",
        "pending_changes": "TEXT NOT NULL DEFAULT '{}'",
        "rejection_reason": "VARCHAR(1000) NOT NULL DEFAULT ''",
    }
    with engine.begin() as connection:
        for name, definition in additions.items():
            if name not in columns:
                connection.execute(
                    text(f"ALTER TABLE properties ADD COLUMN {name} {definition}")
                )


def _ensure_user_columns() -> None:
    """Add newer user columns to databases created by earlier app versions."""
    columns = {
        column["name"] for column in inspect(engine).get_columns("users")
    }
    ts_type = (
        "TIMESTAMP WITH TIME ZONE"
        if engine.dialect.name == "postgresql"
        else "DATETIME"
    )
    additions = {
        "password_hash": "VARCHAR(255)",
        "is_activated": "BOOLEAN NOT NULL DEFAULT TRUE",
        "is_suspended": "BOOLEAN NOT NULL DEFAULT FALSE",
        "suspended_at": ts_type,
        "suspended_by": "VARCHAR(64)",
        "suspension_reason": "VARCHAR(500) NOT NULL DEFAULT ''",
        "avatar_url": "VARCHAR(300)",
    }
    with engine.begin() as connection:
        for name, definition in additions.items():
            if name not in columns:
                connection.execute(
                    text(f"ALTER TABLE users ADD COLUMN {name} {definition}")
                )


@asynccontextmanager
async def lifespan(app: FastAPI):
    if settings.auto_create_tables:
        Base.metadata.create_all(bind=engine)
        _ensure_meeting_detail_columns()
        _ensure_property_review_columns()
        _ensure_user_columns()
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
