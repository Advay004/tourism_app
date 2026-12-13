from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Cherai Tourism Connect API"
    environment: str = "development"

    database_url: str = (
        "postgresql+psycopg://cherai:cherai@localhost:5432/cherai"
    )

    jwt_secret: str = "dev-only-secret-change-me-0123456789abcdef"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 1440

    otp_ttl_minutes: int = 5
    otp_max_attempts: int = 5
    otp_max_requests_per_10_min: int = 5

    # Development convenience: return the generated OTP as "debug_otp".
    # Never enable this in production.
    expose_otp_in_response: bool = False

    auto_create_tables: bool = True
    seed_on_startup: bool = False
    seed_demo_password: str = "123456"

    cors_origins: str = "*"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @property
    def cors_origin_list(self) -> list[str]:
        if self.cors_origins.strip() == "*":
            return ["*"]
        return [
            origin.strip()
            for origin in self.cors_origins.split(",")
            if origin.strip()
        ]

    @property
    def is_production(self) -> bool:
        return self.environment.lower() in {"production", "prod"}


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
