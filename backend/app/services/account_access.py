"""Ownership checks for account IDs supplied by the client."""
from __future__ import annotations

from typing import Optional

from fastapi import HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.models import Account


async def require_owned_account(
    db: AsyncSession,
    user_id: str,
    account_id: Optional[str],
) -> None:
    """Reject account IDs that are missing or belong to another user.

    Returns 404 either way so callers cannot probe other users' accounts.
    A null/empty account_id is allowed (unlinked goal, unassigned receipt).
    """
    if not account_id:
        return
    result = await db.execute(
        select(Account.id).where(
            Account.id == account_id,
            Account.user_id == user_id,
        )
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Account not found")
