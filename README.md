# Cherai Tourism Connect

Flutter mobile/desktop app for the Cherai Tourism association. It includes
role-based dashboards, OTP device verification and optional backend
authentication.

> **[Read the User Guide →](USAGE.md)** for signing in, demo credentials and a
> screen-by-screen walkthrough.
>
> **[Backend documentation →](backend/README.md)** for the FastAPI + PostgreSQL
> API, OTP/device flow, demo accounts, Docker setup and tests.

## Running

```bash
flutter pub get
flutter run -d linux   # or: flutter run -d android / chrome
```

For Linux desktop, the helper below sets the required GDK backend and forwards
any arguments to `flutter run`:

```bash
./tool/run_linux.sh
./tool/run_linux.sh --dart-define=API_BASE_URL=http://localhost:8000
```

> On Ubuntu 24.04 (GNOME 46) the Linux desktop build needs the X11 backend
> because of a GTK settings-schema bug:
>
> ```bash
> GDK_BACKEND=x11 flutter run -d linux
> ```
>
> If the console fills with
> `mouse_tracker.dart: '!_debugDuringDeviceUpdate': is not true`, that is the
> Flutter framework bug
> [flutter/flutter#195780](https://github.com/flutter/flutter/issues/195780)
> (a hover/device error leaves the debug mouse tracker latched). Apply the
> verified upstream fix to the active Flutter SDK once:
>
> ```bash
> ./tool/patch_flutter_mouse_tracker.sh
> ```
>
> Re-run it after `flutter upgrade`. Profile and release builds do not use the
> debug assertion and are unaffected:
>
> ```bash
> flutter run -d linux --profile
> ```

## Demo mode (no backend)

When the app is started without `API_BASE_URL` it uses local demo accounts.
Every demo account uses the password `123456`. The first sign-in on a device
asks for the demo OTP `123456`; after that the device is remembered.

| Role | Mobile | Password |
|---|---|---|
| President | `9876543210` | `123456` |
| Secretary | `9876543211` | `123456` |
| Treasurer | `9876543212` | `123456` |
| Executive Committee Member | `9876543213` | `123456` |
| Technology Coordinator | `9876543214` | `123456` |
| Member | `9876543215` | `123456` |
| Representative / General Manager | `9876543216` | `123456` |

The login screen also has a **View demo accounts** link while in demo mode.

Both **Forgot Password** and **Activate Account** work in demo mode:

- Forgot Password: enter a demo mobile, use OTP `123456`, then choose a new
  password. The new password is stored locally and used by subsequent logins.
- Activate Account: enter any 10-digit mobile plus any membership number, use
  OTP `123456`, and set a password. A member account is created locally and
  signed in.

## Connecting a real backend

A complete FastAPI + PostgreSQL backend lives in [`backend/`](backend/README.md).
Start it with Docker:

```bash
cd backend
docker compose up --build
```

The API then listens on <http://localhost:8000> with interactive docs at
<http://localhost:8000/docs>. The Compose stack seeds the same demo accounts
and content shown in the table above, and the pending-activation account
`9876543217` / `CTM-PD-008`. In development it also prints each OTP to the API
logs (`docker compose logs -f api | grep "Development OTP"`), so you can finish
the first-device sign-in without an SMS provider.

Start the app with the API base URL:

```bash
flutter run -d linux \
  --dart-define=API_BASE_URL=http://localhost:8000
```

The client lives in `lib/core/services/api_service.dart`; the URL is read in
`lib/core/config/api_config.dart`. Requests time out after 20 seconds and
errors from `message`, `error` or `detail` fields are shown in the UI.

Content screens call the backend through `lib/core/services/content_service.dart`
and silently fall back to bundled demo data when a request fails, so the app
stays usable offline. Sign in first: the backend requires
`Authorization: Bearer <token>` on content and write requests, and
`ContentService` reads the stored token from `StorageService`. The screens and
their endpoints are:

| Screen | Endpoint |
|---|---|
| Notices | `GET /notices` |
| Events | `GET /events`, `POST /events/{id}/registrations` |
| Documents | `GET /documents` |
| Property | `GET /property`, `POST /property` |
| Benefits | `GET /benefits` |
| Member directory | `GET /directory` |
| Gallery | `GET /gallery` |
| Help desk | `POST /support/tickets` |

### Expected endpoints

All payloads are JSON. Authentication uses `Authorization: Bearer <token>`.

#### `POST /auth/login`

```json
{
  "mobile": "9876543210",
  "password": "secret",
  "device_id": "dev_..."
}
```

Response when the device is known:

```json
{
  "token": "eyJ...",
  "user": {
    "id": "usr_001",
    "name": "Vinoj M.V.",
    "role": "president",
    "mobile": "9876543210",
    "email": "vinoj@example.com",
    "member_id": "CTM-PR-001",
    "property_name": "Cherai Beach Resorts",
    "property_category": "5 Star Beach Resort",
    "room_count": 50,
    "membership_status": "Active",
    "valid_till": "31 Aug 2026",
    "avatar_url": null
  }
}
```

Response for a new device:

```json
{ "requires_otp": true }
```

#### `POST /auth/verify-otp`

```json
{ "mobile": "9876543210", "otp": "123456", "device_id": "dev_..." }
```

Returns the same `{ "token": ..., "user": ... }` shape as login.

#### `POST /auth/resend-otp`

```json
{ "mobile": "9876543210", "device_id": "dev_..." }
```

Returns any 2xx response when a new OTP was sent.

#### `GET /auth/me`

Returns `{ "user": { ... } }` (a flat user object is also accepted). Used to
refresh the profile when the app starts.

#### `POST /auth/logout`

Called with the bearer token. The local session is cleared even if this fails.

#### `POST /auth/forgot-password`

```json
{ "mobile": "9876543210" }
```

Requests a password-reset OTP.

#### `POST /auth/reset-password`

```json
{ "mobile": "9876543210", "otp": "123456", "password": "new-secret" }
```

Completes the reset after the OTP is verified.

#### `POST /auth/activate`

```json
{ "mobile": "9876543210", "membership_no": "CTM-MB-006" }
```

Requests an activation OTP for a pending member.

#### `POST /auth/activate/verify`

```json
{
  "mobile": "9876543210",
  "membership_no": "CTM-MB-006",
  "otp": "123456",
  "password": "new-secret",
  "device_id": "dev_..."
}
```

Returns the usual `{ "token": ..., "user": ... }` shape and signs the new
member in.

### Roles

Role values accepted by the client (aliases such as `technology_coordinator`
and `representative_general_manager` are also handled):

`president`, `secretary`, `treasurer`, `executive_committee`,
`tech_coordinator`, `member`, `representative`.

The role returned by the backend selects the dashboard in
`lib/core/config/role_dashboard.dart`.

### Route guards and permissions

`lib/app/routes.dart` redirects unauthenticated users to `/login`. The signed-in
role is checked against `lib/core/config/route_permissions.dart`; blocked routes
open a `/forbidden` screen instead.

| Route | Allowed roles |
|---|---|
| `/settings` | President, Technology Coordinator |
| `/committee` | President, Secretary, Treasurer, Executive Committee |

All other authenticated routes are available to every role. The More menu hides
entries the current role cannot open.

## Localization

The app ships English and Malayalam. The language can be changed from the login
screen, Profile and Settings; the choice is persisted with
`shared_preferences`. Strings live in
`lib/core/localization/app_localizations.dart`, and `flutter_localizations`
provides localized Material widgets.

## Brand assets

- `assets/logos/cherai_tourism_logo.png` — app logo.
- `assets/images/cherai_beach.jpg`, `gallery_sunset.jpg`,
  `gallery_backwaters.jpg`, `gallery_resort.jpg` — Cherai photography.

Photo attribution and licenses are listed in `assets/images/CREDITS.md`
(Wikimedia Commons, CC BY-SA).

## Session handling

- Token: stored with `flutter_secure_storage`.
- Cached profile: `shared_preferences`.
- Device id: generated once per install and sent with login so the backend can
  require an OTP for new devices.
- `Keep Me Signed In` controls whether a session is restored on launch.
- Cached profile and token are both cleared on logout.

## Notes

- Payments features have been removed from this build.
- Brand images are bundled from `assets/images/` and `assets/logos/`; if an
  asset is missing the UI falls back to a solid colour and a text logo.
- `flutter analyze` reports no issues and `flutter test` covers role
  dashboards, content models, permissions, localization and demo storage.

## Running the desktop build

```bash
flutter build linux --debug
GDK_BACKEND=x11 flutter run -d linux
```
