"""Account IDs supplied by the client must belong to the signed-in user."""
import pytest
from fastapi import HTTPException
from unittest.mock import AsyncMock, MagicMock

from app.services.account_access import require_owned_account


def _db_returning(account_id):
    result = MagicMock()
    result.scalar_one_or_none.return_value = account_id
    db = AsyncMock()
    db.execute.return_value = result
    return db


@pytest.mark.asyncio
async def test_null_account_is_allowed():
    db = AsyncMock()
    await require_owned_account(db, "user-1", None)
    db.execute.assert_not_called()


@pytest.mark.asyncio
async def test_owned_account_passes():
    db = _db_returning("acct-1")
    await require_owned_account(db, "user-1", "acct-1")
    db.execute.assert_awaited_once()


@pytest.mark.asyncio
async def test_foreign_or_missing_account_is_404():
    db = _db_returning(None)
    with pytest.raises(HTTPException) as exc:
        await require_owned_account(db, "user-1", "acct-other")
    assert exc.value.status_code == 404
    assert exc.value.detail == "Account not found"
