"""Password reset emails must not send the token to a web domain."""
from unittest.mock import AsyncMock, patch

import pytest

from app.services import email_service


@pytest.mark.asyncio
async def test_reset_token_only_appears_in_app_link():
    with patch.object(email_service, "send_email", AsyncMock(return_value=True)) as send:
        assert await email_service.send_password_reset_email(
            to="user@example.com", raw_token="tok123"
        )

    deep = f"{email_service.settings.APP_DEEP_LINK_RESET}?token=tok123"
    for part in ("html", "text"):
        body = send.await_args.kwargs[part]
        assert deep in body
        assert "tok123" not in body.replace(deep, "")
        assert "http://" not in body and "https://" not in body
