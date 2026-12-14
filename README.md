# Wastech

Static demo of an airport / site waste-bin operations app for Android and iOS. There is no backend and no network API. All data lives in a local SQLite database on the device.

The first launch creates the database and seeds demo users, bins, routes, alerts, tasks, weights, inspections, and attendance. Later launches reuse that database, so create, edit, delete, sign-in, and weight entries persist. Log out clears only the session.

## Run

```bash
flutter pub get
flutter run
```

Use an Android or iOS device or emulator. The app asks for camera, photo, and location permission. If location or the camera is unavailable, the demo still continues: sign-in stores `0,0` when GPS is off, and every QR step includes a bin list.

## Demo logins

Password for every user is `1234`.

| Username   | Role       | Name         |
|------------|------------|--------------|
| supervisor | supervisor | Ravi Kumar   |
| handler1   | handler    | Suresh Patel |
| handler3   | handler    | Anil Reddy   |

Forgot password checks the username and mobile saved for that user, then accepts the static OTP `123456`. No SMS is sent.

## Roles

After login, Home shows shift status and work counts for the signed-in account.

- Supervisors see open route tasks and open inspections across the team. The menu includes My Staff and Offline Bins.
- Drivers and bin handlers see their open route tasks and complaints. The work tabs use the same account filters.

The supervisor picks a route and a 2-hour shift window (10–12, 12–2, 2–4, 4–6). Bins for that route load automatically — no manual bin add. Streams for weigh-in come from those bins. Drivers and bin handlers enter weight during an active shift after a matching QR scan or by picking the matching bin from the fallback list.
