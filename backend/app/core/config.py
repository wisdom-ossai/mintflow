from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import List
from urllib.parse import urlparse


def usable_sentry_dsn(raw: str | None) -> str | None:
    """Return a DSN only when it is a real Sentry URL (https://<key>@host/project).

    Placeholders like ``https://your-sentry-dsn`` have no public key and must
    not be passed to sentry_sdk — that raises BadDsn and kills the process.
    """
    dsn = (raw or "").strip()
    if not dsn:
        return None
    parsed = urlparse(dsn)
    if parsed.scheme not in ("http", "https"):
        return None
    if not parsed.hostname or not parsed.username:
        return None
    if not (parsed.path or "").strip("/"):
        return None
    return dsn


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    # App
    APP_ENV: str = "development"
    APP_NAME: str = "Mint2Save API"
    APP_VERSION: str = "1.0.0"
    SECRET_KEY: str
    ALLOWED_ORIGINS: str = "http://localhost:4444"
    SCHEDULER_ENABLED: bool = True
    TRIAL_DAYS: int = 7
    APP_PUBLIC_URL: str = "https://mintflow.app"
    # Deep link base for mobile password reset (Flutter scheme)
    APP_DEEP_LINK_RESET: str = "mintflow://reset-password"

    # Database (Railway Postgres in prod; local docker-compose for dev)
    DATABASE_URL: str

    # JWT / sessions
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_MINUTES: int = 15
    REFRESH_TOKEN_DAYS: int = 30
    PASSWORD_RESET_MINUTES: int = 60

    # Google Sign-In — Web client ID used as audience for ID token verify
    GOOGLE_CLIENT_ID: str = ""
    # Optional extra audiences (iOS/Android client IDs)
    GOOGLE_CLIENT_IDS: str = ""

    # Sign in with Apple — iOS bundle ID is the identity-token audience
    APPLE_BUNDLE_ID: str = "app.mintflow.ios"
    # Optional extra audiences (Services ID for Android/web)
    APPLE_CLIENT_IDS: str = ""

    # Resend transactional email
    RESEND_API_KEY: str = ""
    EMAIL_FROM: str = "Mint2Save <noreply@mint2save.com>"

    # Plaid
    PLAID_CLIENT_ID: str
    PLAID_SECRET: str
    PLAID_ENV: str = "sandbox"
    PLAID_WEBHOOK_URL: str = ""

    # Anthropic
    ANTHROPIC_API_KEY: str
    CLAUDE_MODEL: str = "claude-sonnet-4-20250514"

    # Firebase
    FIREBASE_CREDENTIALS_PATH: str = "./firebase-credentials.json"

    # RevenueCat
    REVENUECAT_WEBHOOK_SECRET: str = ""
    REVENUECAT_ENTITLEMENT_GROWTH: str = "growth"
    REVENUECAT_ENTITLEMENT_PRO: str = "pro"

    # Stripe (unused — prefer RevenueCat for mobile IAP)
    STRIPE_SECRET_KEY: str = ""
    STRIPE_WEBHOOK_SECRET: str = ""

    # Sentry — empty/unset disables the SDK entirely
    SENTRY_DSN: str = ""

    RATE_LIMIT_PER_MINUTE: int = 60

    @property
    def allowed_origins_list(self) -> List[str]:
        return [o.strip() for o in self.ALLOWED_ORIGINS.split(",") if o.strip()]

    @property
    def sentry_dsn(self) -> str | None:
        """Return a usable DSN, or None when Sentry should stay off."""
        return usable_sentry_dsn(self.SENTRY_DSN)

    @property
    def is_production(self) -> bool:
        return self.APP_ENV == "production"

    @property
    def is_development(self) -> bool:
        return self.APP_ENV == "development"

    @property
    def google_audiences(self) -> List[str]:
        ids = [self.GOOGLE_CLIENT_ID.strip()] if self.GOOGLE_CLIENT_ID.strip() else []
        for part in self.GOOGLE_CLIENT_IDS.split(","):
            p = part.strip()
            if p and p not in ids:
                ids.append(p)
        return ids

    @property
    def apple_audiences(self) -> List[str]:
        ids = [self.APPLE_BUNDLE_ID.strip()] if self.APPLE_BUNDLE_ID.strip() else []
        for part in self.APPLE_CLIENT_IDS.split(","):
            p = part.strip()
            if p and p not in ids:
                ids.append(p)
        return ids


@lru_cache
def get_settings() -> Settings:
    return Settings()
