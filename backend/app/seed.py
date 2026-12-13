"""Idempotent demo data for local development and tests."""

from __future__ import annotations

from datetime import timedelta

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .config import settings
from .models import (
    Benefit,
    Document,
    Event,
    GalleryItem,
    Notice,
    Property,
    PropertyAmenity,
    PropertyOutlet,
    PropertyRoom,
    PropertyStaff,
    User,
    utcnow,
)
from .security import hash_password

DISTRICT = "Ernakulam, Kerala - 683514"
LOCATION = "Cherai Beach Road, Vypin Island"


def _property(
    db: Session,
    *,
    id: str,
    name: str,
    category: str,
    room_count: int,
    registration_no: str,
    rooms: list[tuple[str, str, str]],
    amenities: list[str],
    outlets: list[tuple[str, str]],
    banquet_halls: list[tuple[str, str]],
    staff: list[tuple[str, str]],
) -> Property:
    prop = Property(
        id=id,
        name=name,
        category=category,
        location=LOCATION,
        district=DISTRICT,
        registration_no=registration_no,
        room_count=room_count,
    )
    prop.rooms = [
        PropertyRoom(type=room_type, count=count, price=price)
        for room_type, count, price in rooms
    ]
    prop.amenities = [PropertyAmenity(name=name) for name in amenities]
    prop.outlets = [
        PropertyOutlet(kind="outlet", name=name, description=description)
        for name, description in outlets
    ] + [
        PropertyOutlet(kind="banquet", name=name, description=description)
        for name, description in banquet_halls
    ]
    prop.staff = [
        PropertyStaff(name=name, role=role, status="Active Access")
        for name, role in staff
    ]
    db.add(prop)
    return prop


def _seed_properties(db: Session) -> dict[str, Property]:
    props = {
        "prp_001": _property(
            db,
            id="prp_001",
            name="Cherai Beach Resorts",
            category="5 Star Beach Resort",
            room_count=50,
            registration_no="KTD-2024-CH-0891",
            rooms=[
                ("Beachfront Deluxe Rooms", "20 Units", "₹ 6,500 / night"),
                ("Heritage Suite Villas", "15 Units", "₹ 9,500 / night"),
                ("Garden Pool Villas", "15 Units", "₹ 12,000 / night"),
            ],
            amenities=[
                "Swimming Pool",
                "Ayurvedic Spa",
                "Free High-Speed WiFi",
                "Direct Beach Access",
            ],
            outlets=[
                ("Sunset Grill & Seafood", "Multi-cuisine Beachfront Restaurant"),
                ("Waves Coffee & Bakery", "24/7 All-day Dining Cafe"),
                ("Ocean Breeze Ayurvedic Spa", "Wellness & Rejuvenation"),
            ],
            banquet_halls=[
                (
                    "Grand Ballroom",
                    "Capacity: 350 Guests • Air Conditioned • AV Ready",
                ),
                (
                    "Beachfront Lawns",
                    "Capacity: 600 Guests • Outdoor Weddings & Tourism Galas",
                ),
            ],
            staff=[
                ("Rajesh Kumar", "General Manager"),
                ("Anjali Nair", "Front Desk Operations"),
                ("Suresh V.", "Security & Operations"),
            ],
        ),
        "prp_002": _property(
            db,
            id="prp_002",
            name="Blue Waters Resort",
            category="4 Star Resort",
            room_count=40,
            registration_no="KTD-2024-CH-0892",
            rooms=[
                ("Lagoon View Rooms", "24 Units", "₹ 5,200 / night"),
                ("Poolside Cottages", "16 Units", "₹ 7,800 / night"),
            ],
            amenities=["Swimming Pool", "Multi-cuisine Restaurant", "WiFi"],
            outlets=[
                ("Blue Lagoon Restaurant", "Seafood & Kerala Cuisine"),
                ("Sunset Deck Bar", "Poolside Beverages"),
            ],
            banquet_halls=[
                ("Conference Hall", "Capacity: 150 Guests • Projector Ready"),
            ],
            staff=[
                ("Manu Joseph", "Resort Manager"),
                ("Divya R.", "Guest Relations"),
            ],
        ),
        "prp_003": _property(
            db,
            id="prp_003",
            name="Sea Lagoon Health Resort",
            category="3 Star Resort",
            room_count=30,
            registration_no="KTD-2024-CH-0893",
            rooms=[
                ("Garden Rooms", "20 Units", "₹ 4,200 / night"),
                ("Ayurveda Suites", "10 Units", "₹ 6,900 / night"),
            ],
            amenities=["Ayurvedic Spa", "Yoga Pavilion", "WiFi"],
            outlets=[
                ("Sattva Kitchen", "Vegetarian & Ayurvedic Meals"),
                ("Wellness Cafe", "Herbal Teas & Juices"),
            ],
            banquet_halls=[
                ("Yoga Hall", "Capacity: 60 Guests • Open Air"),
            ],
            staff=[
                ("Dr. Leena Mathew", "Wellness Director"),
                ("Vineeth P.", "Operations Manager"),
            ],
        ),
        "prp_004": _property(
            db,
            id="prp_004",
            name="Cherai Palace",
            category="Heritage Hotel",
            room_count=25,
            registration_no="KTD-2024-CH-0894",
            rooms=[
                ("Heritage Rooms", "15 Units", "₹ 5,800 / night"),
                ("Royal Suites", "10 Units", "₹ 9,200 / night"),
            ],
            amenities=["Heritage Courtyard", "Restaurant", "WiFi"],
            outlets=[
                ("Palace Dining Hall", "Traditional Kerala Sadya"),
                ("Courtyard Cafe", "All-day Dining"),
            ],
            banquet_halls=[
                ("Durbar Hall", "Capacity: 200 Guests • Heritage Venue"),
            ],
            staff=[
                ("Krishnan Nambiar", "General Manager"),
                ("Meera S.", "Front Office"),
            ],
        ),
        "prp_005": _property(
            db,
            id="prp_005",
            name="Lagoon Bay Resort",
            category="3 Star Resort",
            room_count=22,
            registration_no="KTD-2024-CH-0895",
            rooms=[
                ("Backwater Cottages", "12 Units", "₹ 4,800 / night"),
                ("Family Villas", "10 Units", "₹ 7,100 / night"),
            ],
            amenities=["Kayaking", "Restaurant", "WiFi"],
            outlets=[
                ("Bay Breeze Restaurant", "Local & Continental Cuisine"),
            ],
            banquet_halls=[
                ("Lagoon Pavilion", "Capacity: 100 Guests • Waterfront"),
            ],
            staff=[
                ("Arun Das", "Resort Manager"),
                ("Nithya K.", "Activities Coordinator"),
            ],
        ),
        "prp_006": _property(
            db,
            id="prp_006",
            name="Palm Shore Homestay",
            category="Homestay",
            room_count=8,
            registration_no="KTD-2024-CH-0896",
            rooms=[
                ("Garden Rooms", "5 Units", "₹ 2,500 / night"),
                ("Family Room", "3 Units", "₹ 3,800 / night"),
            ],
            amenities=["Home-cooked Meals", "Bicycle Hire", "WiFi"],
            outlets=[
                ("Palm Shore Kitchen", "Home-style Kerala Breakfast"),
            ],
            banquet_halls=[],
            staff=[
                ("Deepak Menon", "Host"),
                ("Latha Menon", "Caretaker"),
            ],
        ),
        "prp_007": _property(
            db,
            id="prp_007",
            name="Backwater Retreat",
            category="4 Star Resort",
            room_count=18,
            registration_no="KTD-2024-CH-0897",
            rooms=[
                ("Backwater View Rooms", "12 Units", "₹ 5,400 / night"),
                ("Private Pool Villas", "6 Units", "₹ 11,500 / night"),
            ],
            amenities=["Infinity Pool", "Spa", "Kayaking", "WiFi"],
            outlets=[
                ("Retreat Restaurant", "Farm-to-table Dining"),
                ("Sunset Bar", "Backwater Views"),
            ],
            banquet_halls=[
                ("Retreat Lawns", "Capacity: 180 Guests • Outdoor Events"),
            ],
            staff=[
                ("Priya Thomas", "General Manager"),
                ("Jibin K.", "Guest Services"),
            ],
        ),
    }
    db.flush()
    return props


def _seed_users(db: Session, props: dict[str, Property]) -> None:
    password = hash_password(settings.seed_demo_password)
    valid_till = "31 Aug 2026"

    demo_users = [
        (
            "usr_001",
            "Vinoj M.V.",
            "9876543210",
            "vinoj@cheraitourism.com",
            "president",
            "CTM-PR-001",
            "prp_001",
        ),
        (
            "usr_002",
            "Shaju Antony",
            "9876543211",
            "shaju@cheraitourism.com",
            "secretary",
            "CTM-SC-002",
            "prp_002",
        ),
        (
            "usr_003",
            "Saiju T.V.",
            "9876543212",
            "saiju@cheraitourism.com",
            "treasurer",
            "CTM-TR-003",
            "prp_003",
        ),
        (
            "usr_004",
            "Anoop Kumar",
            "9876543213",
            "anoop@cheraitourism.com",
            "executive_committee",
            "CTM-EC-004",
            "prp_004",
        ),
        (
            "usr_005",
            "Rahul Nair",
            "9876543214",
            "rahul@cheraitourism.com",
            "tech_coordinator",
            "CTM-TC-005",
            "prp_005",
        ),
        (
            "usr_006",
            "Deepak Menon",
            "9876543215",
            "deepak@cheraitourism.com",
            "member",
            "CTM-MB-006",
            "prp_006",
        ),
        (
            "usr_007",
            "Priya Thomas",
            "9876543216",
            "priya@cheraitourism.com",
            "representative",
            "CTM-RP-007",
            "prp_007",
        ),
    ]

    for user_id, name, mobile, email, role, member_id, property_id in demo_users:
        db.add(
            User(
                id=user_id,
                name=name,
                mobile=mobile,
                email=email,
                role=role,
                member_id=member_id,
                property_id=property_id,
                membership_status="Active",
                valid_till=valid_till,
                is_activated=True,
                password_hash=password,
            )
        )

    # Pending membership used to exercise the activation flow.
    db.add(
        User(
            id="usr_008",
            name="Anjali Menon",
            mobile="9876543217",
            email="anjali@cheraitourism.com",
            role="member",
            member_id="CTM-PD-008",
            property_id=None,
            membership_status="Pending Activation",
            valid_till="",
            is_activated=False,
            password_hash=None,
        )
    )


def _seed_notices(db: Session) -> None:
    now = utcnow()
    rows = [
        Notice(
            id="not_001",
            title="Executive Committee Meeting Scheduled",
            message=(
                "The monthly Executive Committee meeting will be held at "
                "Renai Blue Waters, Cherai on 12th August 2026 at 11:00 AM. "
                "All committee members are requested to attend."
            ),
            category="event",
            category_label="Meeting Notice",
            published_at=now - timedelta(hours=2),
            attachment_name="Agenda_Aug2026.pdf",
        ),
        Notice(
            id="not_002",
            title="Cherai Beach Environment & Cleanliness Drive",
            message=(
                "Cherai Tourism Connect in association with the local Grama "
                "Panchayat is organizing a Beach Cleaning Drive on 21st "
                "September 2026 at 8:00 AM. Refreshments will be provided "
                "for participating resort staff."
            ),
            category="announcement",
            category_label="Community Drive",
            published_at=now - timedelta(days=1),
        ),
        Notice(
            id="not_003",
            title="New CRZ Regulations & Tourism Guidelines Update",
            message=(
                "Official circular from the Kerala Tourism Department "
                "regarding modified Coastal Regulation Zone permissions for "
                "beachside properties in Ernakulam District."
            ),
            category="circular",
            category_label="Official Circular",
            published_at=now - timedelta(days=3),
            attachment_name="Govt_Circular_CRZ_2026.pdf",
        ),
        Notice(
            id="not_004",
            title="Voice of Cherai - Autumn Edition Released",
            message=(
                "The latest edition of the Voice of Cherai quarterly tourism "
                "magazine is now available in the Documents section."
            ),
            category="announcement",
            category_label="Publication",
            published_at=now - timedelta(days=5),
        ),
    ]
    db.add_all(rows)


def _seed_events(db: Session) -> None:
    rows = [
        Event(
            id="EVT-001",
            title="Cherai Tourism Annual Executive Conclave 2026",
            date_label="28 SEP 2026",
            time_label="10:00 AM - 04:00 PM",
            venue="Grand Ballroom, Cherai Beach Resort",
            category="Executive Meeting",
            seats_left=18,
            description=(
                "Annual conclave of the executive committee and member "
                "resorts."
            ),
        ),
        Event(
            id="EVT-002",
            title="Beach Cleanliness & Sustainable Eco-Drive",
            date_label="15 OCT 2026",
            time_label="06:30 AM - 09:30 AM",
            venue="Cherai Main Beach Promenade",
            category="Social Drive",
            seats_left=-1,
            description=(
                "Community cleanup drive with the local Grama Panchayat."
            ),
        ),
        Event(
            id="EVT-003",
            title="Kerala Tourism Trade Fair & B2B Meetup",
            date_label="12 NOV 2026",
            time_label="09:00 AM - 06:00 PM",
            venue="Muziris Heritage Center",
            category="B2B Trade",
            seats_left=35,
            description=(
                "B2B meetings with tour operators and tourism partners."
            ),
        ),
        Event(
            id="EVT-004",
            title="Monsoon Tourism Promotional Campaign 2026",
            date_label="10 JUL 2026",
            time_label="09:00 AM",
            venue="Cherai Beach",
            category="Promotion",
            seats_left=0,
            is_past=True,
            attendees="Attended by 48 Resort Members",
        ),
        Event(
            id="EVT-005",
            title="CRZ & Coastal Safety Workshop",
            date_label="22 MAY 2026",
            time_label="10:00 AM",
            venue="Cherai Panchayat Hall",
            category="Workshop",
            seats_left=0,
            is_past=True,
            attendees="Attended by 62 Members",
        ),
    ]
    db.add_all(rows)


def _seed_documents(db: Session) -> None:
    rows = [
        (
            "DOC-001",
            "Voice of Cherai - Autumn Edition 2026",
            "Quarterly Magazine",
            "magazines",
            "8.4 MB PDF",
            "15 Aug 2026",
        ),
        (
            "DOC-002",
            "Voice of Cherai - Summer Edition 2026",
            "Quarterly Magazine",
            "magazines",
            "7.2 MB PDF",
            "10 May 2026",
        ),
        (
            "DOC-003",
            "Voice of Cherai - Annual Souvenir 2025",
            "Special Edition",
            "magazines",
            "14.1 MB PDF",
            "20 Dec 2025",
        ),
        (
            "DOC-004",
            "Kerala CRZ Regulations Update 2026",
            "Official Notification",
            "circulars",
            "2.1 MB PDF",
            "02 Aug 2026",
        ),
        (
            "DOC-005",
            "Ernakulam District Tourism Safety Guidelines",
            "Safety Protocol",
            "circulars",
            "1.8 MB PDF",
            "14 Jun 2026",
        ),
        (
            "DOC-006",
            "Executive Committee Minutes - July 2026",
            "Internal Minutes",
            "minutes",
            "1.1 MB PDF",
            "28 Jul 2026",
        ),
        (
            "DOC-007",
            "Annual General Body Meeting Minutes 2025",
            "AGM Minutes",
            "minutes",
            "3.4 MB PDF",
            "18 Jun 2025",
        ),
        (
            "DOC-008",
            "Cherai Tourism Connect Official Constitution & By-Laws",
            "Legal Governance",
            "bylaws",
            "4.5 MB PDF",
            "01 Jan 2024",
        ),
        (
            "DOC-009",
            "Member Resort Operations Code of Conduct",
            "SOP Document",
            "bylaws",
            "2.8 MB PDF",
            "15 Feb 2024",
        ),
    ]
    db.add_all(
        [
            Document(
                id=doc_id,
                title=title,
                category=category,
                group_key=group,
                file_size=size,
                date_label=date,
            )
            for doc_id, title, category, group, size, date in rows
        ]
    )


def _seed_benefits(db: Session) -> None:
    db.add_all(
        [
            Benefit(
                id="BEN-001",
                category="Dining",
                title="20% OFF Seafood Feast",
                partner="Sunset Grill & Restaurant",
                description=(
                    "Flat 20% discount on all food items for member guests."
                ),
                code="SEAFOOD20",
            ),
            Benefit(
                id="BEN-002",
                category="Spas",
                title="25% OFF Rejuvenation Package",
                partner="AyurMana Wellness Center",
                description=(
                    "Complimentary herbal steam session with any 60-min "
                    "massage."
                ),
                code="AYUR25",
            ),
            Benefit(
                id="BEN-003",
                category="Adventure",
                title="Buy 1 Get 1 Water Sports Voucher",
                partner="Cherai Aqua Sports Club",
                description=(
                    "Jet ski & Speedboat adventure pass for resort guests."
                ),
                code="AQUA2FOR1",
            ),
        ]
    )


def _seed_gallery(db: Session) -> None:
    commons = "https://commons.wikimedia.org/wiki/Special:FilePath/"
    rows = [
        (
            "IMG-001",
            "Cherai Beach at Golden Hour",
            "Beach",
            f"{commons}Cherai_Beach.jpg?width=1400",
        ),
        (
            "IMG-002",
            "Sunset over the Arabian Sea",
            "Sunset",
            f"{commons}Cherai_Beach_03.jpg?width=1400",
        ),
        (
            "IMG-003",
            "Backwaters of Vypin",
            "Backwaters",
            f"{commons}Cherai_Beach_07.jpg?width=1400",
        ),
        (
            "IMG-004",
            "Resort Life in Cherai",
            "Resorts",
            f"{commons}Cherai_Beach_scenery.jpg?width=1400",
        ),
    ]
    db.add_all(
        [
            GalleryItem(
                id=item_id,
                title=title,
                category=category,
                image_url=url,
                sort_order=index,
            )
            for index, (item_id, title, category, url) in enumerate(rows)
        ]
    )


def _count(db: Session, model) -> int:
    return db.scalar(select(func.count()).select_from(model)) or 0


def seed_database(db: Session) -> bool:
    """Populate demo data when the database is empty.

    Returns ``True`` when anything was inserted.
    """
    inserted = False

    if _count(db, User) == 0:
        props = _seed_properties(db)
        _seed_users(db, props)
        inserted = True

    if _count(db, Notice) == 0:
        _seed_notices(db)
        inserted = True

    if _count(db, Event) == 0:
        _seed_events(db)
        inserted = True

    if _count(db, Document) == 0:
        _seed_documents(db)
        inserted = True

    if _count(db, Benefit) == 0:
        _seed_benefits(db)
        inserted = True

    if _count(db, GalleryItem) == 0:
        _seed_gallery(db)
        inserted = True

    db.commit()
    return inserted


__all__ = ["seed_database"]
