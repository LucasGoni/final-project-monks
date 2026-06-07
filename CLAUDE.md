# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repo layout

Two independent workspaces, each with its own toolchain:

- `frontend/` — Flutter web app (`monk_doc`), Dart SDK ^3.11.3
- `backend/functions/` — Firebase Cloud Functions, TypeScript, Node 20
- Firebase project ID `monkdoc-17a9f` (defined in `backend/.firebaserc`); functions deploy to region `us-central1`
- `firebase.json` and `.firebaserc` live in `backend/`, not the repo root — run `firebase` commands from `backend/`
- Deploy is GCP-native: App Engine (frontend) + `gcloud functions` (backend), with Firestore + rules the only thing on Firebase. CI/CD runs via two Cloud Build triggers (region `us-central1`) on push to `main`: `cloudbuild.backend.yaml` and `cloudbuild.frontend.yaml` (repo root). Full runbook in `scripts/DEPLOY.md`.

## Commands

### Frontend (run from `frontend/`)

```bash
flutter pub get                                              # install deps
flutter run -d chrome                                       # run web app
flutter analyze                                             # lint (flutter_lints)
flutter test                                                # all tests
flutter test test/widget_test.dart --plain-name "<pattern>" # single test
```

### Backend functions (run from `backend/functions/`)

```bash
npm install                                   # install deps
npm run build                                 # tsc → lib/
npm run lint                                  # tsc --noEmit (no ESLint)
npm test                                      # Jest (ts-jest)
npm run test:coverage                         # Jest + coverage (threshold: 80% lines)
npx jest src/path/to/file.test.ts             # single test file
npm test -- -t "<name pattern>"               # single test by name
npm run serve                                 # build + firebase emulators:start --only functions
npm run deploy                                # firebase deploy --only functions
```

## Frontend architecture

Stack: Flutter web + `flutter_riverpod` + `go_router` + Firebase (`firebase_auth`, `cloud_firestore`, `cloud_functions`).

### Key files under `frontend/lib/`

- `main.dart` — initializes Firebase, wraps app in `ProviderScope`, mounts `MaterialApp.router`.
- `core/router/app_router.dart` — single `GoRouter` with auth-aware redirect: unauthenticated users go to `/login`, authenticated users on auth pages go to `/dashboard`. A `ShellRoute` wraps every authenticated page with `AppShell`. Don't hardcode paths — use `AppRoutePaths` and `AppRouteNames` constants.
- `shared/providers/app_providers.dart` — **central state and provider hub**. Contains the Firebase service providers (`firebaseAuthProvider`, `firebaseFirestoreProvider`, `firebaseFunctionsProvider`), the `AppSessionController` (`NotifierProvider<AppSessionState>`) with the current user + document/review caches, and all Firestore stream providers (`firestoreDocumentListingProvider`, `firestoreReviewsStreamProvider`, `recentDocumentsFirestoreProvider`, `firestoreSearchProvider`, `usersProvider`, `lockServiceProvider`, etc.). When adding a Firestore-backed feature, extend providers here rather than adding a new repository file.
- `features/<feature>/{data,domain,presentation}/` — feature-based layering. Mock datasources/repositories still exist in `data/` but newer screens consume the Firestore stream providers in `app_providers.dart` directly.
- `shared/models/` — domain models; `UserRole` carries Spanish aliases (`administrador`/`revisor`). `DocumentDetail` has `.fromFirestore`/`.toFirestore` methods.
- `shared/mocks/mock_data.dart` — initial-state mocks used as fallback by `resolveMockState`. Activated via `?state=` query param (`parseUiStateVariant`) — a design preview tool, not production state.

### Firestore data model (frontend view)

- `users/{uid}` — `email`, `fullName`, `initials`, `role`, `memberSince`
- `documents/{docId}` — `title`, `parentId`, `markdownContent`, `isDeleted` (soft-delete), `isFolder`, `versionNumber`/`versionLabel`/`currentVersionId`, lock fields (`isLocked`, `lockedByUserId`, `lockedByFullName`, `lockedAt`). Subcollection `versions/{versionId}` holds immutable revisions.
- `reviews/{reviewId}` — `documentId`, `requestedByFullName`, `status` (`Pendiente` | `Aprobada` | `Rechazada`), `createdAt`, `decidedAt`

### Critical conventions

- **Locking**: document writes in `AppSessionController._saveDocumentRevision` are transactional; a lock older than 1 hour is treated as expired. Preserve this contract when touching document writes.
- **Login**: `loginWithAllowedEmail` checks an allow-list in `users`, then calls `signInAnonymously`. Session sync runs through `FirebaseAuth.authStateChanges()` in `AppSessionController.build`.
- **Role changes** must go through the `setUserRole` callable (`assignUserRole` in `AppSessionController`), never as a direct Firestore write from the client.

### Layer responsibilities (frontend)

| Layer | Knows about | Returns / Owns | Does NOT |
|---|---|---|---|
| `shared/models` | Nothing (Dart + Firestore types) | Domain models + `.fromFirestore`/`.toFirestore` | Import widgets, Riverpod, or navigation |
| `shared/providers/app_providers.dart` | Firebase SDKs, `shared/models` | Firebase service providers, `AppSessionController`, Firestore stream providers | Hold UI state, import widgets |
| `features/<f>/data` | `shared/models`, Firestore | Mock datasources / repos (legacy), feature-local helpers | Be referenced by new screens — extend `app_providers.dart` instead |
| `features/<f>/presentation` | Providers from `app_providers.dart`, `shared/models` | Screens, widgets, screen-local controllers | Read Firestore directly, mutate session state outside the controller |

## Backend architecture

Stack: Firebase Functions v2 (callable) + v1 (auth trigger), `firebase-admin`, TypeScript with `NodeNext` modules, Jest + ts-jest.

### Key files under `backend/functions/src/`

- `index.ts` — re-exports the **19 deployed functions**: 2 Gen1 auth triggers (`onAuthUserCreated`, `onAuthUserDeleted`) + 17 Gen2 HTTPS callables (`bootstrapUserSession`, `setUserRole`, `setUserStatus`, `saveDocument`, `searchDocuments`, `createDocument`, `createDocumentFromMarkdownFile`, `createFolder`, `renameFolder`, `moveDocumentToFolder`, `lockDocument`, `unlockDocument`, `deleteDocument`, `restoreDocumentVersion`, `sendDocumentToReview`, `approveReviewRequest`, `rejectReviewRequest`). A future pass migrates the 2 Gen1 triggers to the `bootstrapUserSession` callable — see `PLAN-migracion-functions-v2.md` (repo root).
- `auth/functions/` — one file per function. Pattern: a pure `*Logic(request)` function (unit-testable) + an `onCall`/trigger wrapper that calls `toHttpsError(error)` in a try/catch. Tests target the Logic, not the wrapper.
- `shared/errors/app-error.ts` — throw `AppError` from services; `toHttpsError` converts it at the Cloud Function boundary. Never throw `HttpsError` inside services.
- `shared/auth/assert-admin.ts` — reads the caller's role from **Firestore** (not claims) to authorize admin-only calls.
- `users/domain/user-profile.ts` — `UserRole` / `UserStatus` types, `UserProfile`, `SessionBootstrap`, and `normalizeUserRole` (accepts English + Spanish aliases). The frontend `UserRole` enum mirrors this set — keep them in sync.
- `users/services/provision-user-profile.service.ts` — all domain operations. Every role/status change must call `setCustomUserClaims` alongside the Firestore write so claims and Firestore stay aligned.
- `core/firebase/admin-app.ts` — single `initializeApp()` at module load. Use `getAdminAuth()` / `getAdminFirestore()` everywhere; don't call `initializeApp()` elsewhere.
- `config/constants.ts` — collection names and defaults (`DEFAULT_ROLE = 'reader'`, `DEFAULT_STATUS = 'active'`, `DEFAULT_WORKSPACE_ID = 'default'`).

### TypeScript conventions

- Relative imports require the `.js` extension even in `.ts` files (NodeNext module resolution): `import { x } from './foo.js'`.
- Tests live in `__tests__/` subfolders colocated with the source file under test.
- `noUnusedLocals` is enabled — unused imports will fail the build.

## Testing patterns (frontend)

Test files mirror `lib/`: `lib/features/<f>/presentation/x.dart` → `test/features/<f>/presentation/x_test.dart`.

Override providers in unit tests using a `ProviderContainer` — no external mock library required:

```dart
// Implement a fake in test/ — no mock library needed.
class FakeDocumentListing { /* list-backed implementation */ }

ProviderContainer makeContainer({List<DocumentDetail>? docs}) {
  final container = ProviderContainer(
    overrides: [
      if (docs != null)
        firestoreDocumentListingProvider.overrideWith(
          (ref) => Stream.value(docs),
        ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

test('listing returns documents', () async {
  final container = makeContainer(docs: [mockDocument]);
  final result = await container.read(firestoreDocumentListingProvider.future);
  expect(result, [mockDocument]);
});
```

For widget tests, wrap the widget under test in `ProviderScope(overrides: [...])` with the same override list.

Pattern adapted from `curso_flutter` course materials.

## Lint (frontend)

`frontend/analysis_options.yaml` applies only the defaults from `package:flutter_lints/flutter.yaml`. There are no custom lint rules. Run `flutter analyze` from `frontend/` to check.

## When adding a new feature (frontend)

1. If the data lives in Firestore, add the stream or callable provider in `shared/providers/app_providers.dart` — do not create a new repo in `features/<f>/data/` unless it is a mock or transitional layer.
2. If the model is new, add it in `shared/models/` with `.fromFirestore`/`.toFirestore` methods.
3. If the feature touches session state, document writes with locking, or role changes, go through `AppSessionController` — never write directly to Firestore from a screen.
4. For role or status changes: use the `setUserRole` callable (`assignUserRole` in `AppSessionController`), never a direct Firestore write from the client.
5. Add the screen in `features/<f>/presentation/`, consuming providers via `ref.watch`.
6. Register the route in `core/router/app_router.dart` using constants from `AppRoutePaths`/`AppRouteNames`. Authenticated routes go inside the `ShellRoute` that mounts `AppShell`.

## Things to verify, not assume

- Firestore security rules live at `backend/firestore.rules` (referenced by `backend/firebase.json` as `firestore.rules`). They must stay **inside** `backend/` — firebase-tools v15 rejects a rules path outside the Firebase project dir (`Error: ... is outside of project directory`). Publish with `firebase deploy --only firestore:rules --project monkdoc-17a9f` run from `backend/`.
- `frontend/README.md` is the default Flutter scaffold — ignore its content.
- Some providers in `app_providers.dart` are commented out or transitioning (e.g. mock vs. Firestore search). Read the current file before assuming which implementation is active.
