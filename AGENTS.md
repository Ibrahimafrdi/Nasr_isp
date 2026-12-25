# NASR ISP — Agent Rules

Flutter Web + Firebase ISP management system. Admin and Employee roles. Being turned into a multi-tenant product (see "Multi-tenancy").

## Stack and architecture
- Flutter Web, BLoC, GetIt (`getIt`), GoRouter (ShellRoute + auth redirect), Firestore.
- Layer flow: `RemoteDataSource → RepositoryImpl → UseCase → BLoC → Page`.
- BLoCs: `registerFactory`. Everything else: `registerSingleton`.
- No `Either` wrappers. Plain async/await with try/catch.
- Enums live in `app_constants.dart`. Models barrel: `shared/models/models.dart`.
- Use `features/auth/data/models/user_model.dart`. Never `core/models/user_model.dart`.
- Presentation code must not call Firestore directly. All Firestore access stays in data sources.

## Data integrity (never violate)
- `CustomerStatus` has 4 values: `active`, `expiringSoon`, `expired`, `inactive`. Never 2.
- `connectionType`: code uses `wireless` / `opticalFibre`; legacy Firestore data may contain `fiber`. Normalize at the model layer.
- Never combine `orderBy` with `whereIn`. Sort in memory.
- Soft-delete only for packages (`isActive: false`). Customers reference `packageId`.
- Payment status: normalize legacy `completed`/`pending` to `paid`/`unpaid`/`partial` on read.
- Stock deduction only on transition to `Completed`, inside a transaction.
- Backdated installations: empty `itemsUsed`, no stock deduction, no profit calculation.

## Security / RBAC
- Employees must never see cost or profit data: `costPrice`, `packageCostAtBilling`, `unitCost`, `laborCost`, `equipmentCost`, `materialCost`, `installationProfit`, expenses, earnings of others.
- UI hiding is not security. Do not add new cost/profit fields to documents readable by employees.
- Do not edit `firestore.rules` unless the task says so. Rule changes must be tested in the Firebase emulator.

## Production data safety
- Never run scripts against production Firestore without explicit instruction.
- Every data script defaults to dry-run and writes only with `--apply`.

## Scope discipline
- Change only the layer and files named in the task. A presentation-only task must not touch BLoC, usecases or data layer.
- Do not refactor unrelated code. If you find a non-critical bug, list it at the end of your reply and leave it.
- Do not add dependencies without asking.
- Business or pricing questions: flag them for the client, do not decide.

## Multi-tenancy (in progress, branch `saas`)
- Target paths: `tenants/{tenantId}/<collection>`. Tenant and role come from Firebase Auth custom claims.
- All collection access goes through one tenant-aware wrapper. Never write `FirebaseFirestore.instance.collection('customers')` in new code.
- No hardcoded company name, `NASR-` invoice prefix, `PKR`, or country code `92` in new code. Read them from tenant settings.

## Definition of done
1. `flutter analyze` reports no errors or new warnings.
2. `flutter test` passes.
3. `flutter build web` succeeds.
4. Reply lists: files changed, anything skipped, bugs noticed but not fixed.
