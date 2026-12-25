from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user, require_roles
from ..models import ByeLaw, User

router = APIRouter(tags=["byelaws"])


@router.get("/byelaws")
def list_byelaws(
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> dict:
    rows = db.scalars(select(ByeLaw).order_by(ByeLaw.published_at.desc())).all()
    return {"data": [{"id": b.id, "title": b.title, "version": b.version, "content": b.content, "published_at": b.published_at.isoformat()} for b in rows]}


@router.post("/byelaws", status_code=201)
def create_byelaw(
    title: str,
    content: str,
    version: str = "1.0",
    db: Session = Depends(get_db),
    _: User = Depends(require_roles("president", "secretary")),
) -> dict:
    b = ByeLaw(title=title.strip(), content=content.strip(), version=version.strip())
    db.add(b)
    db.commit()
    db.refresh(b)
    return {"message": "Bye-law published.", "data": {"id": b.id}}


__all__ = ["router"]