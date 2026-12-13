# Cherai Tourism Connect — User Guide

This guide explains how to sign in and use every part of the Cherai Tourism
Connect app. For backend/API details, see [README.md](README.md).

---

## 1. Before you start

You can run the app in two modes:

| Mode | What you need | Behaviour |
|---|---|---|
| **Demo mode** | Nothing | Uses built-in sample accounts and sample content |
| **Connected mode** | A backend URL | Uses real authentication and content APIs |

Run in demo mode:

```bash
flutter pub get
GDK_BACKEND=x11 flutter run -d linux
```

Run against a backend:

```bash
GDK_BACKEND=x11 flutter run -d linux \
  --dart-define=API_BASE_URL=https://your-api.example.com/v1
```

> The `GDK_BACKEND=x11` prefix is required on Ubuntu 24.04 with GNOME 46.
> On Android, Chrome or macOS/iOS simply use `flutter run -d <device>`.

---

## 2. Demo credentials

All demo accounts use:

- **Password:** `123456`
- **OTP:** `123456`

| Role | Mobile number |
|---|---|
| President | `9876543210` |
| Secretary | `9876543211` |
| Treasurer | `9876543212` |
| Executive Committee Member | `9876543213` |
| Technology Coordinator | `9876543214` |
| Member | `9876543215` |
| Representative / General Manager | `9876543216` |

In demo mode the login screen also shows a **View demo accounts** link that
lists these accounts.

---

## 3. First-time sign in

1. Open the app and wait for the splash screen.
2. Enter a mobile number and password.
3. Tap **Sign In**.
4. On a new device, an OTP screen appears. Enter `123456` (demo mode).
5. On the **Security Setup** screen you may enable biometric login. Tap
   **Continue** to finish.
6. You are taken to the dashboard for your role.

After the first successful OTP verification the device is remembered, so later
sign-ins only need mobile number and password.

### Keep me signed in

The **Keep Me Signed In** checkbox on the login screen controls whether your
session is restored automatically the next time the app starts.

---

## 4. Getting around

After sign-in the app has four bottom tabs and a centre **+** button:

| Item | What it opens |
|---|---|
| **Home** | Your role-specific dashboard and quick actions |
| **Events** | Upcoming events, registrations and past events |
| **+** | Quick Actions sheet |
| **Notices** | Association notices and circulars |
| **More** | Directory, gallery, documents, help desk, profile, settings |

### Quick Actions (+)

- Member Directory
- Register for Event
- Scan Belong Card / QR
- Contact Committee
- Report Issue / Help Desk

---

## 5. Home dashboard

The home screen adapts to your role. Every role gets:

- A greeting card with your name, role and property
- A role banner explaining the dashboard
- Membership status chips
- **Quick Access** tiles relevant to your role
- **Role Tools** cards for larger tasks
- The *Voice of Cherai* banner

Quick examples:

| Role | Focus |
|---|---|
| President | Committee oversight, directory, notices, documents |
| Secretary | Member records, meeting coordination, notices |
| Treasurer | Membership register, official records, committee contacts |
| Executive Committee | Committee actions, event planning, directory |
| Technology Coordinator | App settings, directory, technical documents |
| Member | Property, BELONG card, events, benefits |
| Representative | Property profile, guest benefits, directory |

---

## 6. Notices

1. Open the **Notices** tab.
2. Use the search box or category chips: **All**, **Announcements**,
   **Events**, **Circulars**.
3. Tap a notice to read it. It is marked as read automatically.
4. Use **Mark All Read** to clear the unread badge.
5. If a notice has an attachment, tap **Download** in the detail sheet.

Unread notices show a red dot and the bottom-tab badge count.

---

## 7. Events

1. Open the **Events** tab.
2. Browse the three tabs:
   - **Upcoming** — events open for registration
   - **My Registrations** — events you have registered for
   - **Past Events** — completed events with attendance details
3. On an upcoming event tap **Register Now**.
4. Choose the number of delegates (1–5) and tap **Confirm Registration**.
5. Registration is sent to the backend when connected; in demo mode it is
   accepted locally.
6. Past events may offer meeting minutes via the PDF button.

Pull down on any list to refresh from the backend.

---

## 8. BELONG card and QR

1. Open **More → BELONG** or use the dashboard tile.
2. View your digital member card with membership number, property and validity.
3. Tap the QR icon to open **Member QR Code & Scanner**.
4. The **My QR Code** tab shows a scannable member QR.
5. The **Scan Member QR** tab lets you verify another member's card.
6. Use the share icon to share your card details.

---

## 9. Member benefits

1. Open **Member Benefits** from the dashboard or **More**.
2. Browse offers by category: Dining, Spas, Banquet Halls, Adventure, Culture,
   Shopping.
3. Tap a category to filter; tap **Reset Filter** to show all offers.
4. Each offer shows the partner, discount, description and coupon code.
5. Tap **Redeem Offer** to record the redemption.

---

## 10. Documents

1. Open **More → Documents**.
2. Use the tabs:
   - **Voice of Cherai** — association magazine editions
   - **Govt Circulars & CRZ** — official notifications
   - **Meeting Minutes**
   - **By-Laws & SOPs**
3. Search by title or category.
4. Tap the download icon to open the document link (when available).

---

## 11. My Property

Property details are available to every role.

1. Open the **My Property** tile.
2. The hero card shows the property name, location and category.
3. Open each section:
   - **Property Details** — registration number, district, contact person
   - **Rooms & Facilities** — room types, rates and amenities
   - **Restaurants & Spa** — listed outlets
   - **Banquet & Events** — banquet halls and capacities
   - **Gallery** — property photos
   - **Staff / Representatives** — authorised staff and access status
4. Tap the pencil icon or **View / Update Details** to edit the property name
   and room count, then **Save Changes**.

---

## 12. Member directory

1. Open **More → Directory** (or Quick Actions).
2. Search by member name, property or role.
3. Filter by **All**, **Office Bearers**, **Committee** or **Members**.
4. Each card shows the member's role, property, mobile number and email.

---

## 13. Committee contacts

Available to President, Secretary, Treasurer and Executive Committee members.

1. Open **More → Important Contacts**.
2. Use the **Office Bearers** and **Committee Members** tabs.
3. Tap a contact to call or email them.

Other roles are redirected to the **Access Restricted** screen if they try to
open this section directly.

---

## 14. Gallery

1. Open **More → Gallery**.
2. Filter photos by category.
3. Tap a photo to open a full-screen preview.
4. Pull down or tap refresh to reload the gallery from the backend.

---

## 15. Help desk

1. Open **More → Help Desk** (or Quick Actions → Report Issue).
2. Choose a category: Account & Login, Membership, Events, Technical Issue,
   Other.
3. Enter a subject and describe the issue.
4. Tap **Submit Ticket**.
5. The request is sent to `POST /support/tickets` when connected; in demo mode
   it is accepted locally.
6. Contact details and common FAQs are shown on the same screen.

---

## 16. Profile and settings

### Profile

Open **More → My Profile** to see your name, role, membership ID, property,
mobile number and email. You can also:

- Enable or disable biometric login
- Toggle **Keep Me Signed In**
- Change the app language
- Log out

### Settings

Available to the **President** and **Technology Coordinator** only.

Open **More → Settings** to manage:

- Language (English / Malayalam)
- Push notifications
- Biometric login
- Keep me signed in
- App version / about
- Logout

Other roles do not see the Settings tile and are redirected to the
**Access Restricted** screen if they open `/settings` directly.

---

## 17. Language

You can switch between **English** and **മലയാളം** from:

- The login screen
- My Profile
- Settings

The choice is saved on the device and applied again on the next launch.
Material widgets, navigation, auth screens, settings, help desk, gallery and
key dashboard labels are localised.

---

## 18. Forgot password

1. On the login screen tap **Forgot Password?**.
2. Enter your registered mobile number and tap **Send OTP**.
3. Enter the OTP, your new password and confirm it.
4. Tap **Reset Password**.
5. Return to the login screen and sign in with the new password.

In demo mode the OTP is `123456`, and the new password is stored locally.
Use **Resend OTP** if needed.

---

## 19. Activate account (first-time members)

1. On the login screen tap **First Time Login / Activate Account**.
2. Enter your registered mobile number and membership number.
3. Tap **Send Activation OTP**.
4. Enter the OTP (`123456` in demo mode), then create and confirm a password.
5. Tap **Activate Account**.
6. You are signed in automatically and taken to your dashboard.

In demo mode any 10-digit mobile number and any membership number work, and a
member account is created locally.

---

## 20. Logging out

Use any of these:

- **More → Settings → Logout**
- **More → My Profile → Logout**
- Home screen menu (three dots) → **Logout**

You will be returned to the login screen and the stored session is cleared.

---

## 21. Demo mode vs connected mode

| Behaviour | Demo mode | Connected mode |
|---|---|---|
| Login | Built-in accounts | `POST /auth/login` |
| OTP | `123456` | Backend-issued |
| Password reset | Stored locally | `POST /auth/reset-password` |
| Activation | Stored locally | `POST /auth/activate/verify` |
| Notices, events, documents, property, benefits, directory, gallery | Bundled samples | Backend APIs |
| Event registration, support tickets, property updates | Accepted locally | Backend APIs |

If a content request fails in connected mode, the app falls back to the bundled
sample data so screens remain usable. Content and write requests are sent with
the bearer token saved at sign-in, so sign in before opening these screens.

The backend lives in [`backend/`](backend/README.md). When it runs with
`EXPOSE_OTP_IN_RESPONSE=true` (the Docker development default), the generated
OTP is logged by the API and included in the JSON response as `debug_otp`, so
you can complete the device or activation flow without an SMS provider.

---

## 22. Troubleshooting

**The app does not start on Ubuntu 24.04**

Use the X11 backend (or the helper script, which sets it for you):

```bash
GDK_BACKEND=x11 flutter run -d linux
./tool/run_linux.sh
```

The error `Settings schema 'org.gnome.settings-daemon.plugins.xsettings' does
not contain a key named 'antialiasing'` is a GNOME 46/GTK issue, not an app bug.

**The console spams `!_debugDuringDeviceUpdate` and the mouse stops working**

This is Flutter framework issue
[#195780](https://github.com/flutter/flutter/issues/195780): one hover or
pointer-device error leaves the debug mouse tracker permanently latched. Apply
the verified upstream fix to the active Flutter SDK:

```bash
./tool/patch_flutter_mouse_tracker.sh
```

Then hot restart the app. Re-run the script after `flutter upgrade`, or use a
profile build (`flutter run -d linux --profile`), where the debug-only
assertion is disabled.

**I changed a demo password and forgot it**

Demo passwords are stored in the app's local preferences. Clear the app data
or uninstall/reinstall the app to restore the default password `123456`.
On Linux, remove the app's shared preferences directory for the bundle.

**Content is not updating from my backend**

- Confirm the app was started with `--dart-define=API_BASE_URL=...`.
- Sign in first; content endpoints return `401` without a valid bearer token.
- Check the endpoints listed in [README.md](README.md#expected-endpoints).
- The app falls back to demo data when a request fails, so a failed request can
  look like unchanged content.
- Verify the backend response uses a JSON list under `data`, `items`, or a
  key named after the endpoint.

**A menu item is missing**

Menu items and routes are role-restricted. For example, **Settings** only
appears for the President and Technology Coordinator, and **Important
Contacts** only appears for committee roles.

**OTP keeps appearing**

The backend (or demo mode) treats each new device as unverified. Complete the
OTP and security setup once per device. In demo mode the device is remembered
after a successful OTP.
