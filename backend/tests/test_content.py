from app.database import SessionLocal
from app.models import UserRoleAssignment


def test_notices(client, auth):
    response = client.get("/notices", headers=auth)
    assert response.status_code == 200
    data = response.json()["data"]
    assert len(data) == 4
    first = data[0]
    assert first["title"]
    assert first["message"]
    assert first["category"] in {"announcement", "event", "circular"}
    assert first["timestamp"]
    assert "is_read" in first


def test_events(client, auth):
    response = client.get("/events", headers=auth)
    assert response.status_code == 200
    data = response.json()["data"]
    assert len(data) == 5
    upcoming = [event for event in data if not event["is_past"]]
    assert upcoming
    assert upcoming[0]["seats"].endswith("Seats Left")
    assert any(event["seats"] == "Open Access" for event in data)
    assert all("location" in event and "date" in event for event in data)


def test_benefits(client, auth):
    response = client.get("/benefits", headers=auth)
    assert response.status_code == 200
    data = response.json()["data"]
    assert len(data) == 3
    assert all(item["code"] for item in data)


def test_gallery(client, auth):
    response = client.get("/gallery", headers=auth)
    assert response.status_code == 200
    data = response.json()["data"]
    assert len(data) == 4
    assert all(item["image_url"].startswith("https://") for item in data)


def test_directory_excludes_pending_members(client, auth):
    response = client.get("/directory", headers=auth)
    assert response.status_code == 200
    data = response.json()["data"]
    assert len(data) == 4
    assert {item["role_key"] for item in data} >= {
        "president",
        "secretary",
        "member",
    }
    president = next(item for item in data if item["role_key"] == "president")
    assert president["role"] == "President"
    assert president["property_name"] == "Cherai Beach Resorts"
    assert all("mobile" not in item and "email" not in item for item in data)


def test_directory_lists_legacy_role_users_without_role_assignments(
    client, auth
):
    with SessionLocal() as db:
        db.query(UserRoleAssignment).delete()
        db.commit()

    data = client.get("/directory", headers=auth).json()["data"]
    assert len(data) == 4
    assert {item["name"] for item in data} >= {
        "Vinoj M.V.",
        "Shaju Antony",
        "Anoop Kumar",
        "Deepak Menon",
    }


def test_property_shape(client, auth):
    response = client.get("/property", headers=auth)
    assert response.status_code == 200
    prop = response.json()["data"]
    assert prop["name"] == "Cherai Beach Resorts"
    assert prop["room_count"] == 50
    assert len(prop["rooms"]) == 3
    assert set(prop["amenities"]) == {
        "Swimming Pool",
        "Ayurvedic Spa",
        "Free High-Speed WiFi",
        "Direct Beach Access",
    }
    assert len(prop["outlets"]) == 3
    assert len(prop["banquet_halls"]) == 2
    assert len(prop["staff"]) == 3


def test_event_registration_reduces_seats(client, auth):
    before = client.get("/events", headers=auth).json()["data"]
    event = next(item for item in before if item["id"] == "EVT-001")
    assert event["seats_left"] == 18

    response = client.post(
        "/events/EVT-001/registrations",
        json={"delegates": 2},
        headers=auth,
    )
    assert response.status_code == 201
    assert response.json()["registration"]["delegates"] == 2

    after = client.get("/events", headers=auth).json()["data"]
    event = next(item for item in after if item["id"] == "EVT-001")
    assert event["seats_left"] == 16
    assert event["seats"] == "16 Seats Left"


def test_event_registration_is_unique_per_member(client, auth):
    first = client.post(
        "/events/EVT-003/registrations",
        json={"delegates": 1},
        headers=auth,
    )
    assert first.status_code == 201

    duplicate = client.post(
        "/events/EVT-003/registrations",
        json={"delegates": 1},
        headers=auth,
    )
    assert duplicate.status_code == 409


def test_event_registration_rejects_past_events(client, auth):
    response = client.post(
        "/events/EVT-004/registrations",
        json={"delegates": 1},
        headers=auth,
    )
    assert response.status_code == 409


def test_event_registration_validates_delegates(client, auth):
    response = client.post(
        "/events/EVT-001/registrations",
        json={"delegates": 0},
        headers=auth,
    )
    assert response.status_code == 422


def test_support_ticket(client, login_headers):
    auth = login_headers(mobile="9876543215", device_id="dev_support_member")
    response = client.post(
        "/support/tickets",
        json={
            "category": "Dining",
            "subject": "Menu update",
            "message": "Please add the new seasonal menu.",
        },
        headers=auth,
    )
    assert response.status_code == 201
    ticket = response.json()["ticket"]
    assert ticket["status"] == "open"
    assert ticket["category"] == "Dining"

    invalid = client.post(
        "/support/tickets",
        json={"category": "", "subject": "", "message": ""},
        headers=auth,
    )
    assert invalid.status_code == 422


def test_property_update_persists(client, login_headers):
    auth = login_headers(mobile="9876543215", device_id="dev_property_owner")
    response = client.post(
        "/property",
        json={"name": "Cherai Beach Resorts & Spa", "room_count": 64},
        headers=auth,
    )
    assert response.status_code == 200
    data = response.json()["data"]
    assert data["name"] == "Cherai Beach Resorts & Spa"
    assert data["room_count"] == 64

    refreshed = client.get("/property", headers=auth).json()["data"]
    assert refreshed["name"] == "Cherai Beach Resorts & Spa"
    assert refreshed["room_count"] == 64

    me = client.get("/auth/me", headers=auth).json()["user"]
    assert me["property_name"] == "Cherai Beach Resorts & Spa"
    assert me["room_count"] == 64


def test_property_mutations_are_limited_to_owner_or_association_leadership(client, login_headers):
    member_headers = login_headers(mobile="9876543215", device_id="dev_prop_acl")
    admin_headers = login_headers(mobile="9876543214", device_id="dev_prop_acl_admin")
    payload = {"name": "Updated Property", "room_count": 20}

    # Member cannot edit another account's linked property, even if its legacy
    # property owner column is empty.
    assert (
        client.post("/properties/prp_001", json=payload, headers=member_headers)
        .status_code
        == 404
    )
    assert (
        client.post("/properties/prp_006", json=payload, headers=member_headers)
        .status_code
        == 200
    )

    # Technical administrators do not inherit association property permissions.
    assert (
        client.post("/properties/prp_001", json=payload, headers=admin_headers)
        .status_code
        == 403
    )
    assert client.delete("/properties/prp_006", headers=member_headers).status_code in {404, 405}


def test_writes_require_authentication(client):
    assert (
        client.post(
            "/events/EVT-001/registrations", json={"delegates": 1}
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/support/tickets",
            json={"category": "x", "subject": "y", "message": "z"},
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/property", json={"name": "x", "room_count": 1}
        ).status_code
        == 401
    )
