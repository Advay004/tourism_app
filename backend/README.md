# Cherai Tourism Connect — Backend

FastAPI + PostgreSQL backend for the Flutter app. It implements the API
contract in the [root README](../README.md): OTP/device authentication,
member content, event registration, support tickets and property updates.

- **Framework:** FastAPI
- **Database:** PostgreSQL (SQLAlchemy 2.0 ORM, psycopg 3)
- **Auth:** JWT access tokens with server-side session revocation
- **Passwords:** Argon2 (`pwdlib`)
- **OTP:** 6-digit codes, HMAC-SHA256 hashed at rest, 5-minute expiry
- **Tests:** pytest + FastAPI `TestClient`

Interactive API documentation is served at `/docs` (Swagger UI) and
`/redoc` when the API is running.

## Quick start with Docker

```bash
cd backend
cp .env.example .env          # optional: change secrets
docker compose up --build
```

The API listens on <http://localhost:8000>. The Compose stack starts Postgres,
creates the tables, and seeds demo data on first boot. Check it with:

```bash
curl http://localhost:8000/health
```

## Local development (without Docker)

Requirements: Python 3.12+ and a running PostgreSQL instance.

```bash
cd backend
python3 -m venv .venv
.venv/bin/pip install -r requirements-dev.txt

cp .env.example .env          # edit DATABASE_URL if needed
.venv/bin/uvicorn app.main:app --reload --port 8000
```

Tables are created automatically on startup (`AUTO_CREATE_TABLES=true`). Set
`SEED_ON_STARTUP=true` to load the demo accounts and content. There is no
migration tool yet; drop and recreate the database while the schema is still
under development.

Run the tests (they use a throwaway SQLite database and never touch Postgres):

```bash
cd backend
.venv/bin/python -m pytest
.venv/bin/ruff check app tests
```

## Configuration

Settings come from environment variables or a `.env` file in `backend/`.

| Variable | Default | Purpose |
|---|---|---|
| `ENVIRONMENT` | `development` | Set to `production` for production deployments. |
| `DATABASE_URL` | `postgresql+psycopg://cherai:cherai@localhost:5432/cherai` | SQLAlchemy database URL. |
| `JWT_SECRET` | dev-only default | **Must** be replaced with a long random value in production. |
| `JWT_ALGORITHM` | `HS256` | JWT signing algorithm. |
| `ACCESS_TOKEN_MINUTES` | `1440` | Access-token lifetime (24 hours). |
| `OTP_TTL_MINUTES` | `5` | OTP validity window. |
| `OTP_MAX_ATTEMPTS` | `5` | Incorrect guesses before an OTP is burned. |
| `OTP_MAX_REQUESTS_PER_10_MIN` | `5` | OTP request rate limit per mobile number. |
| `EXPOSE_OTP_IN_RESPONSE` | `false` (Compose: `true`) | Adds `debug_otp` to OTP responses. **Development only.** |
| `AUTO_CREATE_TABLES` | `true` | Run `Base.metadata.create_all` on startup. |
| `SEED_ON_STARTUP` | `false` (Compose: `true`) | Insert demo accounts/content when the DB is empty. |
| `SEED_DEMO_PASSWORD` | `123456` | Password for seeded demo accounts. |
| `CORS_ORIGINS` | `*` | Comma-separated origins, or `*`. |

## Demo accounts

Seeded when `SEED_ON_STARTUP=true`. All active accounts use
`SEED_DEMO_PASSWORD` (`123456` by default).

| Role | Mobile | Member ID |
|---|---|---|
| President | `9876543210` | `CTM-PR-001` |
| Secretary | `9876543211` | `CTM-SC-002` |
| Executive Committee | `9876543213` | `CTM-EC-004` |
| System Administrator | `9876543214` | `CTM-SA-005` |
| Member | `9876543215` | `CTM-MB-006` |
| Auditor / Read-only Reviewer | `9876543216` | `CTM-AU-007` |
| Applicant | `9876543218` | `CTM-AP-009` |
| Pending activation | `9876543217` | `CTM-PD-008` |

The pending account has no password. Use **Activate Account** with member ID
`CTM-PD-008` to exercise the activation flow.

## Authentication flow

1. `POST /auth/login` with mobile, password and `device_id`.
2. A known (previously verified) device gets `{ "token": ..., "user": ... }`.
3. A new device gets `{ "requires_otp": true }` plus an OTP.
4. `POST /auth/verify-otp` with the OTP marks the device as trusted and
   returns the token.
5. Send `Authorization: Bearer <token>` on every content/write request.
6. `POST /auth/logout` revokes the server-side session immediately.

In development, `EXPOSE_OTP_IN_RESPONSE=true` adds `debug_otp` to OTP
responses so you can test without an SMS provider:

```json
{
  "message": "This device is not verified. Enter the OTP sent to your mobile.",
  "requires_otp": true,
  "debug_otp": "804730",
  "debug_note": "Development only. Never expose OTPs in production."
}
```

OTP codes are stored as HMAC-SHA256 digests, expire after `OTP_TTL_MINUTES`,
are single-use, and are invalidated when a newer code is requested. Requesting
a new code also counts toward the per-mobile rate limit. A wrong OTP increments
the attempt counter and burns the code after `OTP_MAX_ATTEMPTS`.

The development code is also printed by the API:

```bash
docker compose logs -f api | grep "Development OTP"
```

```text
INFO cherai.otp: Development OTP for 9876543210 (login): 825910
```

That makes it possible to test the Flutter app end to end without an SMS
provider.

Sessions are recorded in `auth_sessions` by JWT id (`jti`). Logging out or
resetting a password sets `revoked_at`, so tokens stop working even before
their `exp` claim.

### Activation and password reset

- `POST /auth/activate` verifies the mobile + member ID pair and sends an
  activation OTP.
- `POST /auth/activate/verify` consumes the OTP, sets the first password,
  marks the membership Active, trusts the device and signs the member in.
- `POST /auth/forgot-password` sends a reset OTP for a known mobile.
- `POST /auth/reset-password` consumes the OTP, updates the password and
  revokes all existing sessions.

## Endpoints

President and Secretary accounts have full access to all backend features, including endpoints otherwise limited to system administrators or other roles.

All endpoints return JSON. Content and write endpoints require a bearer token.

| Method | Path | Auth | Description |
|---|---|---|---|
| GET | `/health` | — | Service + database health. |
| POST | `/auth/login` | — | Password login; may require OTP. |
| POST | `/auth/verify-otp` | — | Verify login OTP and issue a token. |
| POST | `/auth/resend-otp` | — | Send a fresh login OTP. |
| GET | `/auth/me` | Bearer | Current profile. |
| POST | `/auth/logout` | Bearer | Revoke the current session. |
| POST | `/auth/forgot-password` | — | Request a reset OTP. |
| POST | `/auth/reset-password` | — | Reset the password with an OTP. |
| POST | `/auth/activate` | — | Request an activation OTP. |
| POST | `/auth/activate/verify` | — | Activate + sign in. |
| GET | `/notices` | Bearer | Notice feed. |
| POST | `/notices` | President/Secretary | Publish an announcement or circular. |
| GET | `/events` | Bearer | Upcoming and past events. |
| POST | `/meetings` | President/Secretary | Create an online or offline meeting with date, time, location, optional link, agenda, and duration. |
| POST | `/events` | President/Secretary | Create an event. |
| POST | `/events/{id}/registrations` | Bearer | Register delegates for an event. |
| GET | `/benefits` | Bearer | Member benefit offers. |
| GET | `/directory` | Bearer | Activated member directory. |
| GET | `/property` | Bearer | The signed-in member's property. |
| POST | `/property` | Bearer | Update property name and room count. |
| GET | `/properties` | Bearer | The signed-in owner's property records and approval status. |
| GET | `/properties/requests` | Owner | The signed-in owner's property addition and update request history, including authority decisions and before/after details. |
| POST | `/properties` | Bearer | Submit a property for approval. |
| POST | `/properties/{id}` | Bearer | Submit owner changes for approval. |
| POST | `/properties/{id}/gallery` | Owner | Add property photos for review. |
| GET | `/admin/properties` | President/Secretary | Search, filter, sort, and review property records with owner contacts. |
| GET | `/admin/properties/{id}` | President/Secretary | View property and owner details. |
| POST | `/admin/properties/{id}/approve` | President/Secretary | Approve a property or pending changes. |
| POST | `/admin/properties/{id}/reject` | President/Secretary | Reject a property or pending changes. |
| GET | `/gallery` | Bearer | Gallery images. |
| GET | `/support/tickets` | President/Secretary | View help-desk requests with requester details. |
| POST | `/support/tickets` | Bearer | Create a help-desk ticket. |

Create a meeting with `POST /meetings` using a JSON body such as:

```json
{
  "title": "Monthly Association Meeting",
  "mode": "offline",
  "date": "2027-01-10",
  "time": "10:00",
  "location": "Cherai Community Hall",
  "agenda": "Budget review and upcoming events",
  "link": null,
  "duration_minutes": 90
}
```

Offline meetings require a location. The meeting link is optional and can be
provided for either mode.

List responses use the envelope `{ "data": [ ... ] }`, which the Flutter
`ContentService` accepts. Registration and ticket creation return `201`;
validation errors return `422`; authentication errors return `401`; role or
business-rule conflicts return `403`/`409`.

### Example

```bash
# 1. Sign in (new device)
curl -X POST http://localhost:8000/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"mobile":"9876543210","password":"123456","device_id":"dev_curl"}'

# 2. Verify the OTP from debug_otp
curl -X POST http://localhost:8000/auth/verify-otp \
  -H 'Content-Type: application/json' \
  -d '{"mobile":"9876543210","otp":"804730","device_id":"dev_curl"}'

# 3. Call a protected endpoint
curl http://localhost:8000/notices \
  -H "Authorization: Bearer <token>"
```

## Project layout

```
backend/
├── app/
│   ├── config.py          # environment settings
│   ├── database.py        # engine, session factory, Base
│   ├── models.py          # SQLAlchemy tables
│   ├── schemas.py         # Pydantic request models
│   ├── serializers.py     # JSON shapes for the Flutter client
│   ├── security.py        # Argon2 hashing + JWT helpers
│   ├── deps.py            # bearer auth, session checks, role guards
│   ├── seed.py            # idempotent demo data
│   ├── main.py            # FastAPI app, CORS, lifespan, /health
│   ├── routers/
│   │   ├── auth.py
│   │   ├── content.py
│   │   └── actions.py
│   └── services/otp.py    # OTP issue/verify + rate limiting
├── tests/
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
└── requirements-dev.txt
```

## Connecting the Flutter app

Point the app at the API at build/run time:

```bash
flutter run -d linux \
  --dart-define=API_BASE_URL=http://localhost:8000
```

The app's `ContentService` reads the stored bearer token from
`StorageService.getAuthToken()` and sends it with every content and write
request. Sign in first so a token exists; otherwise protected requests return
`401` and the screens fall back to bundled demo content.

## Production checklist

- [ ] Set a strong `JWT_SECRET` (`openssl rand -hex 32`) and keep it secret.
- [ ] Set `ENVIRONMENT=production` and `EXPOSE_OTP_IN_RESPONSE=false`.
- [ ] Replace `debug_otp` with a real SMS provider in `services/otp.py`
      (`issue_otp` is the single integration point).
- [ ] Restrict `CORS_ORIGINS` to known app/web origins.
- [ ] Run behind TLS (reverse proxy such as Caddy, nginx or a cloud LB).
- [ ] Use a managed Postgres instance, automated backups and least-privilege
      credentials.
- [ ] Add a migration tool (Alembic) before changing the schema in production.
- [ ] Keep `AUTO_CREATE_TABLES=false` and `SEED_ON_STARTUP=false`.
- [ ] Monitor `/health`, API latency and `401`/`429` rates.
