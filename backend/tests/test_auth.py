def test_health(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_content_requires_authentication(client):
    for path in (
        "/notices",
        "/events",
        "/benefits",
        "/directory",
        "/gallery",
        "/property",
    ):
        response = client.get(path)
        assert response.status_code == 401, path

    response = client.get("/notices", headers={"Authorization": "Bearer nope"})
    assert response.status_code == 401


def test_login_rejects_unknown_mobile(client):
    response = client.post(
        "/auth/login",
        json={
            "mobile": "9000000000",
            "password": "123456",
            "device_id": "dev_unknown",
        },
    )
    assert response.status_code == 401
    assert "Invalid" in response.json()["detail"]


def test_login_rejects_wrong_password(client):
    response = client.post(
        "/auth/login",
        json={
            "mobile": "9876543210",
            "password": "wrong-password",
            "device_id": "dev_wrong",
        },
    )
    assert response.status_code == 401


def test_new_device_requires_otp_then_returns_token(client):
    login = client.post(
        "/auth/login",
        json={
            "mobile": "9876543210",
            "password": "123456",
            "device_id": "dev_new",
        },
    )
    assert login.status_code == 200
    body = login.json()
    assert body["requires_otp"] is True
    assert body["debug_otp"].isdigit()

    wrong = client.post(
        "/auth/verify-otp",
        json={
            "mobile": "9876543210",
            "otp": "000000",
            "device_id": "dev_new",
        },
    )
    assert wrong.status_code == 400

    verified = client.post(
        "/auth/verify-otp",
        json={
            "mobile": "9876543210",
            "otp": body["debug_otp"],
            "device_id": "dev_new",
        },
    )
    assert verified.status_code == 200
    payload = verified.json()
    assert payload["token"]
    assert payload["user"]["role"] == "president"
    assert payload["user"]["member_id"] == "CTM-PR-001"
    assert payload["user"]["property_name"] == "Cherai Beach Resorts"

    headers = {"Authorization": f"Bearer {payload['token']}"}
    me = client.get("/auth/me", headers=headers)
    assert me.status_code == 200
    assert me.json()["user"]["mobile"] == "9876543210"

    # The device is now trusted, so the next login skips the OTP.
    again = client.post(
        "/auth/login",
        json={
            "mobile": "9876543210",
            "password": "123456",
            "device_id": "dev_new",
        },
    )
    assert again.status_code == 200
    assert again.json()["token"]


def test_resend_otp_rotates_the_code(client):
    login = client.post(
        "/auth/login",
        json={
            "mobile": "9876543211",
            "password": "123456",
            "device_id": "dev_resend",
        },
    )
    first_code = login.json()["debug_otp"]

    resend = client.post(
        "/auth/resend-otp",
        json={"mobile": "9876543211", "device_id": "dev_resend"},
    )
    assert resend.status_code == 200
    second_code = resend.json()["debug_otp"]

    stale = client.post(
        "/auth/verify-otp",
        json={
            "mobile": "9876543211",
            "otp": first_code,
            "device_id": "dev_resend",
        },
    )
    assert stale.status_code == 400

    if first_code != second_code:
        fresh = client.post(
            "/auth/verify-otp",
            json={
                "mobile": "9876543211",
                "otp": second_code,
                "device_id": "dev_resend",
            },
        )
        assert fresh.status_code == 200


def test_logout_revokes_the_session(client, login_headers):
    headers = login_headers(mobile="9876543215", device_id="dev_logout")

    assert client.get("/auth/me", headers=headers).status_code == 200

    logout = client.post("/auth/logout", headers=headers)
    assert logout.status_code == 200

    assert client.get("/auth/me", headers=headers).status_code == 401


def test_password_reset_flow(client, login_headers):
    headers = login_headers(mobile="9876543213", device_id="dev_reset")

    forgot = client.post(
        "/auth/forgot-password", json={"mobile": "9876543213"}
    )
    assert forgot.status_code == 200
    otp = forgot.json()["debug_otp"]

    weak = client.post(
        "/auth/reset-password",
        json={
            "mobile": "9876543213",
            "otp": otp,
            "password": "weak",
        },
    )
    assert weak.status_code == 422

    reset = client.post(
        "/auth/reset-password",
        json={
            "mobile": "9876543213",
            "otp": otp,
            "password": "BrandNew@123",
        },
    )
    assert reset.status_code == 200

    # All existing sessions are revoked after a password change.
    assert client.get("/auth/me", headers=headers).status_code == 401

    old_login = client.post(
        "/auth/login",
        json={
            "mobile": "9876543213",
            "password": "123456",
            "device_id": "dev_reset",
        },
    )
    assert old_login.status_code == 401

    new_login = client.post(
        "/auth/login",
        json={
            "mobile": "9876543213",
            "password": "BrandNew@123",
            "device_id": "dev_reset",
        },
    )
    assert new_login.status_code == 200
    assert new_login.json()["token"]


def test_activation_flow_for_pending_member(client):
    unknown = client.post(
        "/auth/activate",
        json={"mobile": "9876543217", "membership_no": "WRONG-ID"},
    )
    assert unknown.status_code == 404

    request = client.post(
        "/auth/activate",
        json={"mobile": "9876543217", "membership_no": "CTM-PD-008"},
    )
    assert request.status_code == 200
    otp = request.json()["debug_otp"]

    verified = client.post(
        "/auth/activate/verify",
        json={
            "mobile": "9876543217",
            "membership_no": "CTM-PD-008",
            "otp": otp,
            "password": "Activated@123",
            "device_id": "dev_activation",
        },
    )
    assert verified.status_code == 200
    data = verified.json()
    assert data["user"]["membership_status"] == "Active"
    assert data["token"]

    # Activation cannot be repeated.
    repeated = client.post(
        "/auth/activate",
        json={"mobile": "9876543217", "membership_no": "CTM-PD-008"},
    )
    assert repeated.status_code == 409

    login = client.post(
        "/auth/login",
        json={
            "mobile": "9876543217",
            "password": "Activated@123",
            "device_id": "dev_activation",
        },
    )
    assert login.status_code == 200
    assert login.json()["token"]


def test_otp_requests_are_rate_limited(client):
    for _ in range(5):
        response = client.post(
            "/auth/forgot-password", json={"mobile": "9876543214"}
        )
        assert response.status_code == 200

    blocked = client.post(
        "/auth/forgot-password", json={"mobile": "9876543214"}
    )
    assert blocked.status_code == 429


def test_login_requires_valid_payload(client):
    response = client.post(
        "/auth/login",
        json={"mobile": "123", "password": "x", "device_id": ""},
    )
    assert response.status_code == 422
