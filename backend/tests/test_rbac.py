from app.database import SessionLocal
from app.models import UserRoleAssignment


def test_login_returns_roles_list_and_suspension_flag(client, login_headers):
    headers = login_headers(mobile="9876543210", device_id="dev_roles")
    user = client.get("/auth/me", headers=headers).json()["user"]
    assert user["role"] == "president"
    assert user["roles"] == ["president"]
    assert user["is_suspended"] is False


def test_system_admin_separated_from_association_roles(client, login_headers):
    sa_headers = login_headers(mobile="9876543214", device_id="dev_sa")

    # Technical admin can view technical user accounts.
    assert client.get("/admin/users", headers=sa_headers).status_code == 200

    # Technical admin does NOT automatically gain association access.
    assert client.get("/admin/members", headers=sa_headers).status_code == 403
    assert client.get("/applications", headers=sa_headers).status_code == 403
    assert client.get("/safety/incidents", headers=sa_headers).status_code == 403
    assert client.get("/directory", headers=sa_headers).status_code == 403
    assert client.get("/meetings", headers=sa_headers).status_code == 403
    assert client.get("/notices", headers=sa_headers).status_code == 403
    assert client.get("/events", headers=sa_headers).status_code == 403
    assert client.get("/benefits", headers=sa_headers).status_code == 403
    assert client.get("/gallery", headers=sa_headers).status_code == 403
    assert (
        client.post(
            "/admin/users/usr_006/roles",
            json={"role": "president"},
            headers=sa_headers,
        ).status_code
        == 403
    )


def test_legacy_role_without_assignment_still_authorizes_user(client, login_headers):
    president_headers = login_headers(
        mobile="9876543210", device_id="dev_legacy_president"
    )
    with SessionLocal() as db:
        db.query(UserRoleAssignment).filter_by(user_id="usr_001").delete()
        db.commit()

    current = client.get("/auth/me", headers=president_headers)
    assert current.status_code == 200
    assert current.json()["user"]["roles"] == ["president"]
    assert client.get("/directory", headers=president_headers).status_code == 200
    assert client.get("/meetings", headers=president_headers).status_code == 200
    assert client.get("/reports/summary", headers=president_headers).status_code == 200
    assert client.get("/audit/logs", headers=president_headers).status_code == 200
    assert client.get("/admin/members", headers=president_headers).status_code == 200
    assert client.get("/gallery", headers=president_headers).status_code == 200
    assert (
        client.post(
            "/events/EVT-001/registrations",
            json={"delegates": 1},
            headers=president_headers,
        ).status_code
        == 201
    )


def test_association_roles_cannot_administer_technical_accounts(
    client, login_headers
):
    for mobile, device in (
        ("9876543210", "dev_pres_rb"),
        ("9876543211", "dev_sec_rb"),
        ("9876543215", "dev_mem_rb"),
    ):
        headers = login_headers(mobile=mobile, device_id=device)
        assert client.get("/admin/users", headers=headers).status_code == 403
        assert (
            client.post(
                "/admin/users/usr_006/roles",
                json={"role": "system_admin"},
                headers=headers,
            ).status_code
            == 403
        )
        assert (
            client.post(
                "/admin/users/usr_006/suspend",
                json={"reason": "test"},
                headers=headers,
            ).status_code
            == 403
        )


def test_secretary_cannot_create_privileged_role_or_delete_accounts(
    client, login_headers
):
    sec_headers = login_headers(mobile="9876543211", device_id="dev_sec_priv")

    for bad_role in ("president", "secretary", "system_admin", "treasurer"):
        resp = client.post(
            "/admin/members",
            json={
                "name": "Test User",
                "mobile": "9123456780",
                "member_id": "CTM-TST-900",
                "role": bad_role,
            },
            headers=sec_headers,
        )
        assert resp.status_code == 422, bad_role

    # Hard delete endpoint must not exist.
    assert (
        client.delete("/admin/members/usr_008", headers=sec_headers).status_code
        in {404, 405}
    )


def test_multi_role_assignment_and_audit_trail(client, login_headers):
    president_headers = login_headers(mobile="9876543210", device_id="dev_pres_mr")
    member_headers = login_headers(mobile="9876543215", device_id="dev_mem_mr")

    # Initially the plain member cannot view all applications.
    assert client.get("/applications", headers=member_headers).status_code == 403

    # Assign executive_committee role in addition to member.
    add_res = client.post(
        "/admin/users/usr_006/roles",
        json={"role": "executive_committee", "remarks": "Elected to EC"},
        headers=president_headers,
    )
    assert add_res.status_code == 201
    assert set(add_res.json()["data"]["roles"]) == {
        "member",
        "executive_committee",
    }

    # Committee membership does not expose every application without a matter assignment.
    assert client.get("/applications", headers=member_headers).json()["data"] == []

    # Reject legacy/invalid roles.
    assert (
        client.post(
            "/admin/users/usr_006/roles",
            json={"role": "tech_coordinator"},
            headers=president_headers,
        ).status_code
        == 422
    )

    # Remove the added role.
    rem_res = client.delete(
        "/admin/users/usr_006/roles/executive_committee",
        headers=president_headers,
    )
    assert rem_res.status_code == 200
    assert rem_res.json()["data"]["roles"] == ["member"]
    assert client.get("/applications", headers=member_headers).status_code == 403

    remove_last_role = client.delete(
        "/admin/users/usr_006/roles/member",
        headers=president_headers,
    )
    assert remove_last_role.status_code == 200
    assert remove_last_role.json()["data"]["roles"] == []
    assert client.get("/meetings", headers=member_headers).status_code == 403

    # Audit log must capture role assignment and removal.
    logs = client.get("/audit/logs", headers=president_headers).json()["data"]
    actions = {entry["action"] for entry in logs}
    assert "role_assigned" in actions
    assert "role_removed" in actions


def test_suspend_and_reactivate_preserves_history_and_revokes_access(
    client, login_headers
):
    sa_headers = login_headers(mobile="9876543214", device_id="dev_sa_sus")
    member_headers = login_headers(mobile="9876543215", device_id="dev_mem_sus")

    assert client.get("/auth/me", headers=member_headers).status_code == 200

    # Cannot suspend self or remove last active system_admin.
    assert (
        client.post(
            "/admin/users/usr_005/suspend",
            json={"reason": "oops"},
            headers=sa_headers,
        ).status_code
        == 400
    )
    assert (
        client.delete(
            "/admin/users/usr_005/roles/system_admin",
            headers=sa_headers,
        ).status_code
        == 409
    )

    # Suspend member.
    sus = client.post(
        "/admin/users/usr_006/suspend",
        json={"reason": "Policy review"},
        headers=sa_headers,
    )
    assert sus.status_code == 200
    assert sus.json()["data"]["is_suspended"] is True

    # Existing session is immediately invalid.
    assert client.get("/auth/me", headers=member_headers).status_code == 401

    # Fresh login and password reset are blocked while suspended.
    assert (
        client.post(
            "/auth/login",
            json={
                "mobile": "9876543215",
                "password": "123456",
                "device_id": "dev_mem_sus",
            },
        ).status_code
        == 403
    )
    assert (
        client.post(
            "/auth/forgot-password",
            json={"mobile": "9876543215"},
        ).status_code
        == 403
    )

    # Reactivate preserves the user record and allows sign-in again.
    react = client.post(
        "/admin/users/usr_006/reactivate",
        json={"remarks": "Review cleared"},
        headers=sa_headers,
    )
    assert react.status_code == 200
    assert react.json()["data"]["is_suspended"] is False

    again = client.post(
        "/auth/login",
        json={
            "mobile": "9876543215",
            "password": "123456",
            "device_id": "dev_mem_sus",
        },
    )
    assert again.status_code == 200
    assert again.json()["token"]


def test_applicant_and_member_data_visibility(client, login_headers):
    app_headers = login_headers(mobile="9876543218", device_id="dev_app")
    mem_headers = login_headers(mobile="9876543215", device_id="dev_mem_vis")
    auditor_headers = login_headers(mobile="9876543216", device_id="dev_aud_vis")

    # Applicant cannot browse member directory or meetings.
    assert client.get("/directory", headers=app_headers).status_code == 403
    assert client.get("/meetings", headers=app_headers).status_code == 403
    assert client.get("/applications", headers=auditor_headers).json()["data"] == []
    assert client.get("/directory", headers=auditor_headers).status_code == 403
    assert client.get("/safety/incidents", headers=auditor_headers).json()["data"] == []

    # Ordinary member cannot view membership applications list.
    assert client.get("/applications", headers=mem_headers).status_code == 403

    # Applicant can submit and view only their own application.
    created = client.post(
        "/applications",
        json={
            "applicant_name": "Arjun Menon",
            "mobile": "9876543218",
            "property_name": "Arjun Beach Villa",
        },
        headers=app_headers,
    )
    assert created.status_code == 201
    app_id = created.json()["data"]["id"]

    spoofed = client.post(
        "/applications",
        json={
            "applicant_name": "Someone Else",
            "mobile": "9999999999",
            "property_name": "Someone Else's Property",
        },
        headers=app_headers,
    )
    assert spoofed.status_code == 403

    # Secretary can review, but only the President can record the final outcome.
    sec_headers = login_headers(mobile="9876543211", device_id="dev_sec_review")
    assert (
        client.post(
            f"/applications/{app_id}/review?decision=approved",
            headers=sec_headers,
        ).status_code
        == 403
    )
    ec_headers = login_headers(mobile="9876543213", device_id="dev_ec_review")
    assert client.get("/applications", headers=ec_headers).json()["data"] == []
    assert (
        client.post(
            f"/applications/{app_id}/review?decision=approved",
            headers=ec_headers,
        ).status_code
        == 403
    )

    client.post(
        "/applications",
        json={
            "applicant_name": "Other Applicant",
            "mobile": "9999999999",
            "property_name": "Other Villa",
        },
        headers=sec_headers,
    )

    own_apps = client.get("/applications", headers=app_headers).json()["data"]
    assert len(own_apps) == 1
    assert own_apps[0]["mobile"] == "9876543218"


def test_technical_admin_audit_view_is_limited_to_security_actions(
    client, login_headers
):
    sa_headers = login_headers(mobile="9876543214", device_id="dev_sa_audit_scope")
    sec_headers = login_headers(mobile="9876543211", device_id="dev_sec_audit_scope")

    created = client.post(
        "/admin/members",
        json={
            "name": "Audit Scope Test",
            "mobile": "9123456790",
            "member_id": "CTM-AUD-901",
        },
        headers=sec_headers,
    )
    assert created.status_code == 201

    admin_logs = client.get("/audit/logs", headers=sa_headers).json()["data"]
    assert all(log["action"] != "member_record_created" for log in admin_logs)

    president_headers = login_headers(mobile="9876543210", device_id="dev_pres_audit_scope")
    president_logs = client.get("/audit/logs", headers=president_headers).json()["data"]
    assert any(log["action"] == "member_record_created" for log in president_logs)


def test_members_cannot_view_or_rsvp_to_draft_meetings(client, login_headers):
    secretary_headers = login_headers(
        mobile="9876543211", device_id="dev_sec_meeting_acl"
    )
    president_headers = login_headers(
        mobile="9876543210", device_id="dev_pres_meeting_acl"
    )
    member_headers = login_headers(mobile="9876543215", device_id="dev_mem_meeting_acl")
    auditor_headers = login_headers(mobile="9876543216", device_id="dev_aud_meeting_acl")

    created = client.post(
        "/meetings",
        params={"title": "Private draft", "scheduled_at": "2027-01-10T10:00:00"},
        headers=secretary_headers,
    )
    assert created.status_code == 201
    meeting_id = created.json()["data"]["id"]

    assert all(
        meeting["id"] != meeting_id
        for meeting in client.get("/meetings", headers=member_headers).json()["data"]
    )
    assert (
        client.post(
            f"/meetings/{meeting_id}/rsvp",
            params={"status": "attending"},
            headers=member_headers,
        ).status_code
        == 409
    )
    assert (
        client.get(f"/meetings/{meeting_id}/rsvps", headers=auditor_headers).status_code
        == 403
    )

    assert (
        client.post(
            f"/meetings/{meeting_id}/authorise", headers=president_headers
        ).status_code
        == 200
    )
    assert any(
        meeting["id"] == meeting_id
        for meeting in client.get("/meetings", headers=member_headers).json()["data"]
    )


def test_committee_record_grants_are_scoped_expiring_and_revocable(
    client, login_headers
):
    president_headers = login_headers(mobile="9876543210", device_id="dev_pres_grants")
    secretary_headers = login_headers(mobile="9876543211", device_id="dev_sec_grants")
    ec_headers = login_headers(mobile="9876543213", device_id="dev_ec_grants")
    sa_headers = login_headers(mobile="9876543214", device_id="dev_sa_grants")

    application = client.post(
        "/applications",
        json={
            "applicant_name": "Scoped Applicant",
            "mobile": "9999999991",
            "property_name": "Scoped Property",
        },
        headers=secretary_headers,
    )
    assert application.status_code == 201
    application_id = application.json()["data"]["id"]
    assert client.get("/applications", headers=ec_headers).json()["data"] == []

    grant_payload = {
        "user_id": "usr_004",
        "record_type": "application",
        "record_id": application_id,
        "reason": "Assigned for committee review",
        "expires_at": "2030-01-10T10:00:00Z",
    }
    assert (
        client.post(
            "/admin/record-access", json=grant_payload, headers=sa_headers
        ).status_code
        == 403
    )
    response = client.post(
        "/admin/record-access", json=grant_payload, headers=president_headers
    )
    assert response.status_code == 201
    grant_id = response.json()["data"]["id"]

    visible_apps = client.get("/applications", headers=ec_headers).json()["data"]
    assert [item["id"] for item in visible_apps] == [application_id]
    assert (
        client.post(
            "/admin/record-access", json=grant_payload, headers=president_headers
        ).status_code
        == 409
    )
    assert (
        client.post(
            "/admin/record-access",
            json={**grant_payload, "expires_at": "2020-01-01T00:00:00Z"},
            headers=president_headers,
        ).status_code
        == 422
    )

    assert (
        client.post(
            f"/admin/record-access/{grant_id}/revoke", headers=president_headers
        ).status_code
        == 200
    )
    assert client.get("/applications", headers=ec_headers).json()["data"] == []


def test_auditor_can_read_only_individually_granted_records(client, login_headers):
    president_headers = login_headers(mobile="9876543210", device_id="dev_pres_aud_grants")
    secretary_headers = login_headers(mobile="9876543211", device_id="dev_sec_aud_grants")
    auditor_headers = login_headers(mobile="9876543216", device_id="dev_aud_grants")

    assert client.get("/admin/members", headers=auditor_headers).json()["data"] == []
    assert client.get("/admin/properties", headers=auditor_headers).json()["data"] == []
    assert client.get("/audit/logs", headers=auditor_headers).json()["data"] == []

    member_response = client.post(
        "/admin/record-access",
        json={
            "user_id": "usr_007",
            "record_type": "member",
            "record_id": "usr_001",
            "reason": "Membership record audit",
            "expires_at": "2030-01-10T10:00:00Z",
        },
        headers=president_headers,
    )
    assert member_response.status_code == 201

    property_response = client.post(
        "/admin/record-access",
        json={
            "user_id": "usr_007",
            "record_type": "property",
            "record_id": "prp_001",
            "reason": "Property record audit",
            "expires_at": "2030-01-10T10:00:00Z",
        },
        headers=president_headers,
    )
    assert property_response.status_code == 201

    assert [
        row["id"] for row in client.get("/admin/members", headers=auditor_headers).json()["data"]
    ] == ["usr_001"]
    assert [
        row["id"] for row in client.get("/admin/properties", headers=auditor_headers).json()["data"]
    ] == ["prp_001"]
    secretary_created = client.post(
        "/admin/members",
        json={
            "name": "Grant Audit Subject",
            "mobile": "9123456791",
            "member_id": "CTM-AUD-902",
        },
        headers=secretary_headers,
    )
    assert secretary_created.status_code == 201
    all_logs = client.get("/audit/logs", headers=president_headers).json()["data"]
    target_log = next(
        row for row in all_logs if row["action"] == "member_record_created"
    )
    assert client.post(
        "/admin/record-access",
        json={
            "user_id": "usr_007",
            "record_type": "audit_log",
            "record_id": target_log["id"],
            "reason": "Review record creation audit",
            "expires_at": "2030-01-10T10:00:00Z",
        },
        headers=president_headers,
    ).status_code == 201
    auditor_logs = client.get("/audit/logs", headers=auditor_headers).json()["data"]
    assert [row["id"] for row in auditor_logs] == [target_log["id"]]


def test_committee_grants_limit_safety_and_meeting_records(client, login_headers):
    president_headers = login_headers(mobile="9876543210", device_id="dev_pres_scope")
    secretary_headers = login_headers(mobile="9876543211", device_id="dev_sec_scope")
    member_headers = login_headers(mobile="9876543215", device_id="dev_member_scope")
    ec_headers = login_headers(mobile="9876543213", device_id="dev_ec_scope")

    incident = client.post(
        "/safety/incidents",
        json={
            "category": "property",
            "description": "Scoped safety report",
            "location": "Cherai",
        },
        headers=member_headers,
    )
    assert incident.status_code == 201
    incident_id = incident.json()["data"]["id"]
    assert client.get("/safety/incidents", headers=ec_headers).json()["data"] == []

    meeting = client.post(
        "/meetings",
        params={"title": "Committee scoped draft", "scheduled_at": "2027-02-01T10:00:00"},
        headers=secretary_headers,
    )
    assert meeting.status_code == 201
    meeting_id = meeting.json()["data"]["id"]
    assert client.get("/meetings", headers=ec_headers).json()["data"] == []

    for record_type, record_id in (
        ("incident", incident_id),
        ("meeting", meeting_id),
    ):
        response = client.post(
            "/admin/record-access",
            json={
                "user_id": "usr_004",
                "record_type": record_type,
                "record_id": record_id,
                "reason": "Assigned committee review",
                "expires_at": "2030-01-10T10:00:00Z",
            },
            headers=president_headers,
        )
        assert response.status_code == 201

    assert [
        row["id"]
        for row in client.get("/safety/incidents", headers=ec_headers).json()["data"]
    ] == [incident_id]
    assert [
        row["id"]
        for row in client.get("/meetings", headers=ec_headers).json()["data"]
    ] == [meeting_id]
    assert (
        client.get(
            f"/meetings/{meeting_id}/rsvps", headers=ec_headers
        ).status_code
        == 200
    )
