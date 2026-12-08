# ZamtelDesk

Mobile complaint and service-ticket management for Zamtel (ZCAS University final
year project, Mulenga Kapaso 202401802). Flutter + Firebase, rebuilt from the
project report, the research report and the screen recordings of the original app.

## Roles
| Role | Interface | Can do |
|---|---|---|
| Subscriber | All / Open / Closed / Profile | Log complaints (category, urgency, GPS location, optional corporate account and site), track status live |
| Support Agent | Queue / My Work / Profile | Go on/off duty, assign to self, start work, resolve with a note, set priority, add internal comments |
| Administrator | Queue / My Work / Analytics / Users / Orgs / Profile | Everything an agent does, plus assign to the nearest on-duty agent, change user roles, manage corporate accounts and SLA tiers, view analytics |

## Ticket lifecycle
`RECEIVED -> IN_PROGRESS -> (ESCALATED) -> RESOLVED -> CLOSED`. **Resolve** records
the resolution note and notifies the customer; the ticket then waits as Resolved
until staff press **Close ticket** as the final step (optionally with a closing
remark), which notifies the customer again. A ticket can only be closed once it
has been resolved. Staff can **Escalate** a Received or
In Progress ticket (raises it to at least High). Open tickets past their SLA
target (org tier, or 48 h for individuals) are flagged **Overdue** for staff,
with an Overdue filter in the queue and a count on Analytics. Tickets logged
offline show **Pending sync** until Firestore uploads them. Every change is written to `audit_log`
with a server timestamp and the actor (NFR-05).

## Notifications
Each action writes `notifications` documents in the same batch as the change:
customers hear about Received / In Progress / Escalated / Resolved; all staff
are alerted to new and escalated complaints; an agent is told when a ticket is
assigned to them; admins see agent-access requests; users are told when their
role changes. The bell shows them, and while the app is open or in the
background the app raises Android system notifications (tap to open the ticket).
On the Blaze plan, the `onNotificationCreated` Cloud Function also delivers
each one as FCM push (plus SMS for customer status updates), so alerts arrive
when the app is closed; the app shows push and live alerts under one id, so
they never double up.

Check the live connection on the Profile tab (or Analytics for admins):
**Test sync** writes to Firestore, reads it back from the server and times it.

## Corporate accounts and priority
An organisation has an SLA tier: Standard (48 h), Priority (24 h), Critical (4 h).
A ticket logged for a Priority org is raised to at least High, a Critical org to
Critical. The app applies this on create and the Cloud Function enforces it.

## Setup
The Android scaffold, manifest permissions and `minSdk 23` are already in place.
`flutter analyze`, `flutter test` and `flutter build apk --debug` pass.

1. Install the Firebase CLI (`npm install -g firebase-tools`, needs Node.js 22)
   and run `firebase login`.
2. Create a Firebase project, enable **Email/Password** auth, **Firestore** and
   **Cloud Messaging**. Then `dart pub global activate flutterfire_cli && flutterfire configure`
   (choose Android; this overwrites `lib/firebase_options.dart`, adds
   `android/app/google-services.json` and creates `.firebaserc`).
3. `flutter pub get && flutter run`
4. Deploy rules and indexes: `firebase deploy --only firestore`
5. Cloud Functions (needs the Blaze plan):
   ```
   cd functions && npm install && cd ..
   firebase functions:secrets:set AT_API_KEY      # Africa's Talking sandbox key
   firebase deploy --only functions
   ```
   Set `AT_USERNAME` (default `sandbox`) when prompted.
6. **First admin:** register in the app, then in the Firebase console open
   `users/<uid>` and change `role` to `admin`. After that, use the Users tab.
   Tap **Seed Presets** in the Orgs tab to load the 12 corporate accounts.

## Layout
`lib/models` data classes - `lib/services` Auth, Ticket, Audit, Notification,
Organisation, User, Location - `lib/screens` auth / subscriber / staff / shared -
`lib/widgets` shared UI. `firestore.rules` enforces RBAC server-side (NFR-03).

## Known gaps versus the original
- Rebuilt from recordings, so the code is a re-implementation, not the lost source.
  Layout, copy, colours, flows and data model match what was visible.
- Contact details for the preset organisations are only filled in for Bank of
  Zambia (the rest were not legible); edit them in the Orgs tab.
- Planned in the research report but not built: a map view for agent assignment
  (needs a Google Maps API key; the assignment list already ranks agents by distance).
# zamtel-desk
