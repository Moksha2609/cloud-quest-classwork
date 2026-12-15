# Verification report

## Scope

The verification script `functions/verify-emulators.js` exercises local Auth, Firestore, and callable Functions using two temporary learner identities. It checks signed-out denial, owner access, cross-user denial, direct-write denial, grounded and adversarial coach calls, and reward retry. It compares the full progress document before and after retry.

Run from the project root with:

```powershell
firebase emulators:exec --project demo-cloud-quest --only auth,firestore,functions "node functions/verify-emulators.js"
```

The script uses emulator-only identities and prints sanitized results. The progress path is `users/{uid}/progress/today`.

## Device checklist

On Android, register a learner, sign out, sign in, read the challenge, request a hint and an adversarial hint, and complete the challenge. Capture the signed-out and signed-in screens, coach response, and reward. Check the retry with the verification script. Record device and Flutter logs with the screenshots.

## Limits

Device screenshots and a course gateway run require a working Android emulator and course configuration. No course deployment has been made.
