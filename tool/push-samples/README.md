Sample FCM payloads of the notification matrix (docs/testing/notifications-report.md).
Send one to a test device with the Firebase Admin SDK, filling `token`:
`admin.messaging().send({ token, ...JSON.parse(file) })` (data values must be strings).
Never send to real donors; use a local server or `sos_test_allowlist`.
