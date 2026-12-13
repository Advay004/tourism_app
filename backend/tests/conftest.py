import os
import tempfile

# Configure the app before importing it. Environment variables take priority
# over any local .env file, so tests never touch a real database.
_temp_dir = tempfile.mkdtemp(prefix="cherai-tests-")
os.environ["DATABASE_URL"] = f"sqlite:///{_temp_dir}/test.db"
os.environ["JWT_SECRET"] = "test-secret-0123456789abcdef0123456789abcdef"
os.environ["EXPOSE_OTP_IN_RESPONSE"] = "true"
os.environ["AUTO_CREATE_TABLES"] = "true"
os.environ["SEED_ON_STARTUP"] = "true"
os.environ["SEED_DEMO_PASSWORD"] = "123456"
os.environ["CORS_ORIGINS"] = "*"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.database import Base, SessionLocal, engine  # noqa: E402
from app.main import app  # noqa: E402
from app.seed import seed_database  # noqa: E402


@pytest.fixture(scope="session")
def client():
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture(autouse=True)
def fresh_database():
    """Give every test a clean, seeded database."""
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        seed_database(db)
    yield


@pytest.fixture
def login_headers(client):
    """Complete the new-device OTP flow and return bearer headers."""

    def _login(
        mobile: str = "9876543210",
        password: str = "123456",
        device_id: str = "dev_test",
    ) -> dict[str, str]:
        response = client.post(
            "/auth/login",
            json={
                "mobile": mobile,
                "password": password,
                "device_id": device_id,
            },
        )
        assert response.status_code == 200, response.text

        body = response.json()
        if body.get("requires_otp"):
            response = client.post(
                "/auth/verify-otp",
                json={
                    "mobile": mobile,
                    "otp": body["debug_otp"],
                    "device_id": device_id,
                },
            )
            assert response.status_code == 200, response.text
            body = response.json()

        return {"Authorization": f"Bearer {body['token']}"}

    return _login


@pytest.fixture
def auth(login_headers):
    return login_headers()
