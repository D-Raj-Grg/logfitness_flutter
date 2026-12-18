# TASKS — Lord of Gyms Mobile

Check this before starting work. Mark tasks `[x]` the moment they are done.
Add newly discovered tasks under the phase they belong to, or under **Discovered**.
Context: `PLANNING.md` (architecture) · `../logfitness_saas/docs/PRD.md` (product) · `../logfitness_saas/TASKS.md` (backend backlog).

Phase 0 items live in the `logfitness_saas` repo. They are listed here because this app blocks on them; mark them `[x]` here when they land there.

---

## Phase 0 — Backend prerequisites

- [x] Apply the Phase 1 member-spine migrations to the remote project and confirm `members`, `memberships`, `invoices`, `payments` exist with RLS enabled → logfitness_saas
- [x] Backend: member invitation flow — staff invites a member by email, accept sets password and links `auth.users.id` to `members.auth_user_id` (mirror of the staff invite flow) → logfitness_saas
- [x] Backend: link flow that populates `members.auth_user_id` from the accepted invitation (RPC or Edge Function; unique per org, never overwrites an existing link) → logfitness_saas
- [x] Backend: `current_member()` RPC mirroring `current_staff()` — readable before claims exist → logfitness_saas
- [x] Backend: access-token hook emits member claims → logfitness_saas. Shipped as `{org_id, member_id, branch_ids: [home_branch_id]}`: there is no `role` claim, because PostgREST reads that one to pick the Postgres role for the request. Principal type is read off `member_id` vs `staff_role`.
- [x] Backend: member-scope RLS policies — a member reads only their own `members`, `memberships`, `invoices`, `payments`, `attendance`, `class_bookings` rows — with a cross-tenant and cross-member negative test → logfitness_saas
- [x] Backend: QR token mint/verify — built as Postgres RPCs (`mint_qr_token`, `verify_qr_token`), not an Edge Function: the project secret an Edge Function needs cannot be set from this tooling. Short-lived and member-bound; **not single-use** — replay inside the 90s window is stopped by the duplicate same-day check-in guard instead → logfitness_saas
- [x] Backend: class self-booking RPC with capacity check and cancellation window → logfitness_saas Phase 4
- [x] Backend: `device_tokens` table + push fanout Edge Function → logfitness_saas Phase 5 — table, RLS and RPCs tested; the FCM send path is unverified until `FCM_SERVICE_ACCOUNT_JSON` is set in the dashboard
- [x] Backend: define the "authenticated but not yet linked" contract — what a member session sees between sign-in and `auth_user_id` link (analogue of the console's `/auth/link` + refresh marker) → logfitness_saas

## Phase 1 — App foundation

- [x] `flutter create` with org `com.lordofgyms`, project `logfitness_flutter`, platforms `ios,android` only
- [x] `git init`, first commit, push to `https://github.com/D-Raj-Grg/logfitness_flutter.git`
- [x] `.gitignore` covers `.env*`, `*.jks`, `GoogleService-Info.plist`, `google-services.json`
- [x] Pin Flutter/Dart SDK constraint in `pubspec.yaml` (Flutter 3.38, Dart 3.10)
- [x] `analysis_options.yaml` with `flutter_lints` + `custom_lint` + `riverpod_lint`; `flutter analyze` clean
- [x] Add stack deps from `PLANNING.md` §2 — nothing outside the table
- [x] `supabase_flutter` init reading URL and publishable key from `--dart-define` (never committed); document the run command in `README.md`
- [x] Riverpod `ProviderScope` root + `sessionProvider` + `claimsProvider`
- [x] `go_router` skeleton with a single redirect guard (unauthenticated → login)
- [x] Layer folders per `PLANNING.md` §6 with a placeholder repository proving the widget → controller → repository → supabase chain
- [x] freezed models + Dart enums for the member spine, values matched one-to-one to the Postgres enums; unknown value throws
- [x] `Money` formatter ported from `../logfitness_saas/lib/format.ts` — paisa `int` in, `NPR` string out at the render boundary only; unit tests for rounding and negatives
- [x] Date formatter using `orgs.timezone` (default `Asia/Kathmandu`), not the device zone
- [x] Theme: light + dark, Material 3, brand tokens
- [x] CI: `flutter analyze` + `flutter test` on every push

## Phase 2 — Auth and role shell

- [x] Staff login — email + password, same accounts as the web console
- [x] Member login — email + password; accept-invite deep link sets the password on first open
- [x] Post-login link step calling the Phase 0 link flow, then refreshing the session so claims arrive (no redirect loop)
- [x] "Not yet linked" screen — signed in but no `members` row is linked to this auth user
- [x] Role router — routes on `principalProvider`: `member_id` claim → member shell, `staff_role` → staff shell, neither → link step, still resolving → splash, and a linked-but-stale token renders its shell while the refresh lands rather than parking on `/link`
- [x] Session persisted in `flutter_secure_storage`; cold start restores without re-login
- [x] Sign-out clears session, claims, and cached data
- [x] Widget tests for every redirect branch of the guard

## Phase 3 — Member app

> **Removed 2026-12-10 (owner decision).** Gym Tross is staff-only; members use the
> separate LOG Fitness app (`../logfitness_membership_flutter`). Everything below was
> built here and then deleted in 2.0 parity Task 6.1 — see "2.0 parity" further down.
> Kept as history.

Untouched. `lib/features/member/member_shell.dart` is a `TODO(phase-3)` and
nothing in `lib/` calls `mint_qr_token`, `book_class_session` or reads
`class_sessions`; `firebase_messaging` is in `pubspec.yaml` with zero
references behind it. The whole of the parity programme went first, so this
is the largest remaining block of work in the app — and the half that has a
backend waiting for it (Phase 0 is complete).

- [x] Home: plan status, expiry date, days remaining, dues outstanding (reads `members.status`, never computes it)
- [x] Payment history — invoices with status, payments with method and kind; refunds render as negative rows
- [x] QR check-in screen — mint a token from the Edge Function, render it, auto-refresh on expiry
- [x] Class browsing — upcoming `class_sessions` at the home branch, capacity shown
- [x] Self-booking and cancellation via the Phase 0 booking RPC; optimistic UI with rollback on failure
- [x] My bookings list
- [x] Profile — name, phone, home branch; read-only in v1
- [ ] Push registration — write device token on login, delete on sign-out; foreground and background receipt. **Deferred on purpose on 2026-09-12**, when the rest of the notification surface shipped (see "Notifications parity" below): push needs a Firebase project, `google-services.json`/`GoogleService-Info.plist`, an iOS push entitlement, a `POST_NOTIFICATIONS` permission and `FCM_SERVICE_ACCOUNT_JSON` set in the Supabase dashboard — none of which the SMS half needed, and the last of which nobody on this machine can set.
- [x] Member Messages history — a member may already read their own `notification_messages` (the policy shipped with `20260905150200_member_scope_rls.sql`, whose comment says "the Flutter app gets the history for free"). Not built with the staff notification work, because `member_shell.dart` is still a stub: the first member screen should be plan status, not a message log, and building this one first would set the member shell's navigation as a side effect of a staff feature.

## Staff parity programme (decided 2026-09-09)

The staff half of this app is being built to **full parity with the web
console** -- all ~19 console routes and the 33 Server Actions behind them.
That is a scope decision taken on 2026-09-09, and it changes two rules written
here earlier: plan editing is no longer "web console only" (PLANNING.md §4's
"chain administration stays on the web console" now covers branch and staff
administration only), and `visitors` becomes a module of this app.

Parity is cheap in one specific way and expensive in another. Cheap: **every
RPC it needs already exists and is gate-tested upstream.** The console's
`lib/db/*.ts` is 1908 lines of thin wrappers around 37 Postgres functions, so
there is no business logic to re-derive -- CLAUDE.md's "keep logic the Flutter
app will need in the database" was actually honoured. Expensive: it is still
~19 screens. So it is decomposed into six sub-projects, each with its own
spec and plan:

```
A. Staff foundation  --+--> B. Visitors (+ register)
   (prerequisite)      |
                       +--> C. Members read --+--> D. Sales
                                              +--> E. Lifecycle
                                              +--> F. Admin
```

Decisions taken while scoping it, so they are not re-litigated:

- **Repositories mirror the console's `lib/db/*.ts` one-for-one** -- same
  function names, same RPCs. Parity across 37 RPCs is only auditable if the
  correspondence is mechanical. The one deliberate deviation is pagination:
  the console pages by `searchParams`, mobile wants keyset infinite scroll, and
  porting the offset pagination first to fix it later is worse than doing it
  once.
- **Register is pulled forward into B**, out of D. Converting a visitor *is*
  registering a member -- the console's own member form already takes a
  `visitorId` and prefills from it -- so a visitor log that cannot convert is
  the feature with its point removed.
- **The no-local-write-queue rule holds.** B takes cash, which is exactly when
  it would be tempting to break. It stays broken-loudly instead: a write with
  no connection says so and saves nothing. `register_member` and
  `record_payment` are not idempotent, so a replay queue would need
  idempotency keys added upstream first -- a separate scope decision, not a
  detail.
- **Member photo defers to F**, and is a separate action from registration when
  it lands, so a failed upload can never cost the member or the payment that
  was taken with them.

- [x] **A. Staff foundation.** Models regenerated against the live schema (the
      `Member` model was seven columns behind -- `archived_at`/`archived_reason`/
      `archived_by`, `invited_by`/`invited_at`/`accepted_at`,
      `notifications_opt_out` -- and the archive columns are the dangerous half,
      because a staff search that cannot see `archived_at` shows the desk people
      it has deliberately put away). Date-only converter shipped, closing the
      2026-09-05 Discovered item before the write that needed it. `AppFailure`
      maps Postgres error codes to sentences, and exists because the console
      shipped a swallowed `42501` on 2026-09-07 that made a refusal look like
      success. `visitor_kind`/`visitor_status` enums and the `Visitor` model.
- [x] **B. Visitors + register.** Visitor log (list, filter by status/branch/
      date, phone lookup), log a walk-in, edit, mark contacted/lost, and convert
      via `convert_visitor` into a prefilled `register_member` including the
      optional sale block. Shipped 2026-09-09. Not walked in a browser or on a
      device -- see the unchecked item below, which is the same gap Phase 3 and
      Phase 5 carry on the console side.
- [x] **C. Members read.** List with search, filters and pagination (archived
      excluded by default); detail with membership, invoice, payment and
      attendance history; photo display via signed URLs. Two of those did not
      land: **attendance** has no repository in `lib/data/`, so that tab says
      so rather than inventing a query (see Discovered), and **photos** stay
      deferred with the rest of the photo work in sub-project F -- the list and
      the profile render without one.
- [x] **D. Sales.** `renew_membership`, `record_payment`, today's collection
      sheet via `daily_collection`.
- [x] **E. Lifecycle.** `freeze_membership`, `unfreeze_membership`,
      `cancel_membership`, `set_member_left`, `reactivate_member`,
      `adjust_membership_dates`, `refund_payment`, `reverse_payment`. Role-gated
      per PLANNING.md §4: front desk sees neither refund nor cancel -- and the
      hidden button is UX only, the refusal still comes from the database.
- [x] **F. Admin.** Member edit (including `notifications_opt_out`, which
      nothing on this side read before), archive/restore, invite-to-app.
      **Photo capture and upload did not land** and was ticked here in error
      on 2026-09-10 — there is no `lib/data/photos/`, no signed-URL minting,
      and no capture anywhere; corrected 2026-09-11. That leaves the app with
      no member faces at all, on a check-in surface where a face is the point
      (see Discovered, 2026-09-10).

## Announcements (decided 2026-09-18)

The console's broadcast composer comes to this app: one message to every member
and every open walk-in, filtered by branch, by member status and by how recently
a visitor came in. Scoped as full parity with `/announcements` — compose, live
audience count, credit estimate, test send, the list with its delivery
breakdown, cancel, and scheduling.

Two decisions taken while scoping it:

- **A tab inside Messages, not a sixth destination.** The delivery log and the
  announcements list answer adjacent questions about the same table, and the bar
  holds five. The destination gates on `requiresAny`, so the front desk reaches
  it through `sendAnnouncement` while owner and manager reach it through either.
- **The front desk may announce.** This overturns the rule the upstream feature
  shipped with two days earlier, and the pgTAP comment that argued for it. The
  person standing at the door on the morning the gym is shut is the one who
  knows; the reach did not widen with the role, because
  `announcement_branch_scope` bounds a desk to its own branches and
  `jwt_can_announce()` refuses a desk that has none. Migration
  `20260918100000_announcement_front_desk.sql`, with the console's three role
  gates relaxed to match.

- [x] **M. Announcements.** Two enums (`announcement_audience`,
      `announcement_status`) plus `AnnouncementState` on the view model;
      `AnnouncementOverview`, `AnnouncementAudienceCount`, the query value
      objects and `AnnouncementsRepository` with one method per console export;
      the list, audience-count and send controllers; a second live-refresh
      poller; the composer screen, the list tab, the tile, the badge and the
      stop dialog; `MessagesScreen` with the keep-alive wrapper; and
      `StaffCapability.sendAnnouncement`.
- [x] **N. The `announcement` enum value.** Not part of the feature and more
      urgent than it: upstream added it to `notification_event` on 2026-09-17
      and the Dart mirror was not updated, so the first broadcast sent from the
      console would have stopped every row of the delivery log from parsing —
      in a build that was already in App Store review. Build 7 was pulled from
      review because of it.
- [x] **O. The three acknowledgements (2026-09-20).** `member_welcome`,
      `payment_received` and `dues_cleared`, added upstream in
      `20260920100000`. Mirrored *before* anything can emit one rather than
      after an incident: their rules seed disabled, so the console's checkbox
      is what starts them, and this build has to be on phones before a gym
      ticks it. Enum, both label forms, `kEditableTemplateEvents`, the rule
      titles, `kTemplateVariables` and its sample values. `NotificationRule.isDues`
      is gone — the floor and the cadence stopped being the same question when
      the receipt gained a floor and no cadence, so it is `hasMinAmount` and
      `hasRepeat` now, mirroring the console's own split.

### Fees catalogue (2026-10-27)

Mirrors `logfitness_saas`' fees catalogue (see its TASKS.md). Supersedes the fixed card-fee fields of 2026-10-26.

- [x] `Fee` model, `FeesRepository` (read for every seller, write for the owner), `FeeChargeRule`, `validateFee`, `feeSetupProvider` / `feeCatalogueProvider`.
- [x] Settings, Fees: list, add, edit, activate/deactivate; owner only (`StaffCapability.manageFees`). Plan chips plus an "All plans" switch.
- [x] `saleFees` / `feeQuote` mirror `sale_fees()`; renew and register screens quote from the catalogue when the org's switch is on and from the plan's joining fee when it is off. Summary lines show each fee and, on a renewal, each once-fee taken back off.
- [x] Invoice lines and savings banner read the sale's recorded `membership_fees`, with the legacy signup columns as fallback for older sales.
- [x] Plan form shows the plan's fees read-only once the catalogue is on; the legacy joining fee input stays while it is off.
- [x] 2.0 parity Task 1.1: merged into the 2.0 line; `Fee` is freezed + json_serializable (`Fee.fromRow` kept as an alias of `fromJson`); `saleFees` is pinned to the backend's `sale_fees()` by the cases of `supabase/tests/fees.sql`.
- [x] ~~Bump version, build, TestFlight.~~ Superseded 2026-12-10: no 1.6 release; the fees catalogue ships inside the single 2.0.0 release (Task 7.1). That build must still be on every LOG Fitness staff device before the cutover in `logfitness_saas/TASKS.md`.
- [x] A sale never quotes from a guess: the renew screen shows no form, and the register screen no plan picker (and a disabled submit), until `feeSetupProvider` has a value; a failed read shows the failure with a retry. `projectRenewal` takes `feeSetup` as a required argument.

### Discovered

- `find.byType(FilledButton)` does not match `FilledButton.icon`, which builds a
  private subclass; `find.byWidgetPredicate` does. Cost an afternoon of a test
  that looked like a missing button.
- A `@riverpod` notifier read with `container.read(p.notifier)` and no listener
  is disposed at the next `await`, and the following read silently builds a
  fresh one. A test that mutates a notifier then awaits has to `container.listen`
  first, or it is asserting against a brand-new default.

## RFID cards (decided 2026-10-12)

CLAUDE.md's scope list excludes "biometric hardware". The user has decided to
add **RFID card check-in** anyway, and this is that decision recorded rather
than a quiet exception: an ESP32 + RC522 reader at the door posts each tap to
the `rfid-check` edge function, which calls `rfid_check_in` (security definer,
**service-role only**, never callable from any client) to decide allow or deny
and write `attendance` with `method = 'card'`, `checked_in_by = null` and the
reader's `device_id`. Fingerprint and face readers stay out of scope.

Enrolment is tap-first: an unknown card lands in `unassigned_card_scans`, and
the desk assigns it from the member's profile. Device registration and key
rotation are console-only. Staff cards are future work.

- [x] **Data layer.** `MemberCard` and `UnassignedCardScan` (freezed + json,
      the scan reading `devices(name)` off the embed);
      `MemberCardsRepository` -- `liveCard`, `listUnassignedScans` (newest
      `last_seen_at` first, ten), `assign` over `assign_member_card`, `revoke`
      over `revoke_member_card`; `memberLiveCardProvider`; and
      `AttendanceDetail` gains `device_id` / `device_name`.
- [x] **Assign and revoke.** `MemberAdmin.assignCard` / `revokeCard` through
      `_run`, normalising the UID the way the RPC does and refusing a malformed
      one before the round trip; `member_card_sheet.dart` (recent unknown taps
      for `branchScopeProvider`, plus typed entry); the "Access card" tile on
      the member record with replace and revoke-with-reason in its menu. Gated
      on `StaffCapability.checkIn` -- front desk and up, as
      `jwt_can_serve_members()` is.
- [x] **Device attribution.** `AttendanceDetail.checkedInByLabel` falls back
      to `Device · <name>` when no person checked the member in, shown on the
      member's attendance tab.
- [ ] Verify all three against the live database once the `rfid-check-in`
      migrations land upstream (built against the contract; unit tests use
      fake repositories).

## Notifications parity (decided 2026-09-12)

The console's whole notification surface comes to this app. That is a scope
decision taken on 2026-09-12 and it overrides two earlier lines: `CLAUDE.md`'s
"Scope discipline" and `PLANNING.md` §4 both said notification gateway
configuration stayed on the web console. It does not.

Cheap for the same reason the staff parity programme was cheap: **nothing
server-side changes.** Phase 5 upstream put the entire pipeline in Postgres
(pg_cron + pg_net, no Edge Function, no Next.js runtime) precisely so a second
client could reuse it, and `logfitness_saas/lib/db/notifications.ts` is 519
lines of thin wrappers over tables and RPCs that are already gate-tested. So
this is a port, not a design.

Decisions taken while scoping it, so they are not re-litigated:

- **Push is out of scope this round.** Deliberate, not forgotten — see Phase 3.
- **Polling, not realtime.** The console polls every 8s while anything is in
  flight and gives up after 15 minutes. Nothing in this app uses Supabase
  Realtime, and `notification_messages` is not in the realtime publication, so
  a subscription here would be the app's first with no supporting pattern. Two
  mobile-only additions: the poller pauses while the app is backgrounded (a
  phone in a pocket must not burn a query every 8s for a quarter of an hour)
  and refreshes once on resume, which is the web's `window.focus` listener.
- **The member-facing half is deferred to Phase 3**, where it belongs.
- **Repository mirrors `lib/db/notifications.ts` one-for-one**, same method
  names in the same order, for the same reason sub-projects A–F did: parity is
  only auditable if the correspondence is mechanical.

```
G. Foundation --+--> H. Delivery log
  (blocking)    +--> I. Manual send
                +--> J. Settings
                +--> L. Docs (last)
```

- [x] **G. Foundation.** Four enums (`notification_channel`, `notification_event`,
      `notification_provider` as `NotificationProviderKind`, `notification_status`);
      `NotificationMessage`, `NotificationProvider`, `NotificationRule`,
      `NotificationTemplate` and the preview/balance rows; `NotificationsRepository`
      with one method per console export; `smsSegments` in `lib/domain/format/`;
      the label maps; the status badge and the row tile; and three capabilities —
      `sendMemberMessage` (front desk and up, transcribed from
      `member_message_target`, which refuses a trainer), `viewNotificationLog`
      (manager and owner) and `configureNotifications` (owner only).
- [x] **H. Delivery log.** The Messages destination: summary chips, filters,
      keyset scroll, resend and cancel, and the 8s live refresh. The poller
      pauses while the app is backgrounded and refreshes once on resume, which
      the console has no equivalent of and a phone needs.
- [x] **I. Manual send.** Send SMS from the member profile, the member list row,
      the visitor log and the visitor profile; and the profile's Messages tab.
      Bottom sheets rather than dialogs -- a keyboard, a five-line body and a
      reason picker do not fit a phone dialog.
- [x] **J. Settings.** Owner-only: gateway per channel with its write-only Vault
      token, the reminder rules, and the template editor with its segment counter.
      Four channel states, not the console's three: *active row, no token* reads
      as **No token yet**, because calling it Connected would be a lie and
      calling it Not set up would discard the row.
- [x] **L. Docs.** `PLANNING.md`, `CLAUDE.md`, this file and
      `../logfitness_saas/TASKS.md`.

Shipped 2026-09-12. Gates: `dart run build_runner build` with a clean
`git diff` on the generated sources, `flutter analyze`, `dart run custom_lint`
and `flutter test` -- 696 tests, all green. **Not walked on a device**, which is
the same gap Phases 3 and 5 carry. What it has *not* been run against is a
phone; the backend half is live and proven -- the project carries an active
SMSPasal gateway with a Vault-held token, carrier-split sender IDs
(`sender_ntc` / `sender_ncell`), and ten messages already delivered with
`provider_status` 200. So these screens will open on real rows rather than an
empty state, and `../logfitness_saas/docs/notifications.md` §4's "not proven"
list is out of date for SMSPasal (see the Discovered note upstream).

## Phase 4 — Staff front desk

Ticked 2026-09-11 against the code, not from memory: the staff parity
sub-projects B–F built most of this phase on their way past it, and the boxes
were never came back to. Scan-to-confirmation timing is still unmeasured —
nothing here has run on a device (see Discovered, 2026-09-09).

- [x] Scan check-in via `mobile_scanner` verifying against the token RPC (`lib/features/attendance/scan_check_in_screen.dart`; `verify_qr_token` then `check_in_member`, because verifying is not checking in). Built as RPCs, not an Edge Function — see Phase 0. **≤3s not yet measured.**
- [x] Manual check-in fallback by phone search — `lib/features/attendance/check_in_screen.dart`, and it is the default surface with the scanner behind a button
- [x] Check-in result surfaces plan status and dues so the desk can act on an expired or owing member — dues render on the row *before* the check-in, not only in the result banner
- [x] Collect payment via `record_payment` — `lib/features/payments/record_payment_screen.dart`
- [x] Walk-in member signup — `lib/features/members/register_member_screen.dart`; phone-unique-per-org handled through `AppFailure`
- [x] Invite member to the app by email from member detail — `lib/features/members/member_admin_panel.dart`. **Not offered from walk-in signup**; that half is unbuilt
- [x] Renew via `renew_membership` — `lib/features/payments/renew_membership_screen.dart`
- [x] Today's collection sheet via `daily_collection`, grouped by method — `lib/features/payments/collection_sheet_screen.dart`, mounted as the Collection destination
- [ ] Every mutation shows the audit-visible actor (the signed-in staff member) before confirming — nothing reads `currentStaff` in a confirm dialog; the shell names the role in its chrome and that is all

## Phase 5 — Staff member management

Shipped by sub-projects C, D and E; ticked 2026-09-11 against the code.

- [x] Member search and list (phone, name); status chips from `member_status` — `lib/features/members/member_list_screen.dart`, labels pinned to the console's wording by `member_labels.dart`
- [x] Member detail — membership history, invoices, payments, attendance. All four tabs are live; attendance reads `lib/data/attendance/`
- [x] Freeze / unfreeze via `freeze_membership` / `unfreeze_membership` — `lib/features/memberships/membership_action_panel.dart`
- [x] Cancel via `cancel_membership`; mark left via `set_member_left`; reactivate via `reactivate_member`
- [x] Refund via `refund_payment` — reason required, renders as a negative payment — `lib/features/memberships/refund_payment_screen.dart`
- [x] Arrears list via `arrears_report`, filterable by branch — `lib/features/payments/arrears_screen.dart`, ageing buckets read off the row. It was built and then reachable from nothing for a day; mounted on the Reports destination 2026-09-11
- [x] Branch switcher in the staff shell, options limited to `branch_ids[]` from claims — selection exposed as `branchScopeProvider`; an owner's empty claim reads as org-wide, matching the RLS policies. Branch *names* still need a `branches` repository; the switcher shows shortened ids until one lands (see Discovered).
- [x] Role gating in the UI matches `PLANNING.md` §4 (front desk cannot see refund or cancel) — `StaffCapability` is the single declarative table; nav destinations and, once they exist, actions are derived from it. UX only: the database refuses independently and `FailureView` renders that refusal.

## Phase 6 — Staff reports and admin

- [x] Branch and chain collection reports, read-only, date-ranged. Done 2026-12-10 (2.0 Task 2.3): the Collection sheet takes a date range and follows the branch scope
- [ ] Expiring-soon and arrears dashboards for managers and owners. **Arrears half is done** (Phase 5) and is what the Reports destination opens on; expiring-soon is not built, and when it lands Reports becomes an index with both behind it
- [x] Plan catalog view and management (2026-10-07: add, edit, activate/deactivate, mirroring the console's `/plans`; no delete, the console has none) — Settings -> This gym -> Plans (owner and manager, `StaffCapability.managePlans`), with a read-only Branches list beside it; `lib/features/settings/catalogue/`, validators in `lib/domain/validation/plan_form.dart`
- [ ] Class and trainer schedule view (read-only; editing stays on the web console)
- [ ] Trainer shell — own upcoming sessions and attendance marking, if answered yes in Open questions

## Phase 7 — Release

- [x] App icon and splash for iOS and Android
- [x] Bundle ids, signing configs, keystore handling outside the repo. `applicationId` is set; release still builds with `signingConfig = debug`
- [ ] Permission strings — camera (QR scan) is in `ios/Runner/Info.plist` already, notifications is not (and nothing requests them yet — see Phase 3 push)
- [x] iOS privacy manifest and App Store review prerequisites
- [ ] Crash reporting and basic analytics
- [x] Semantic versioning + build number bump in CI
- [x] TestFlight and Play internal-track pipelines
- [ ] Store listing copy and screenshots

## Discovered

- [ ] **2026-12-10** Deleting a visitor is owner-only in the app, but the console and
      the delete policy also admit a manager at their own branches (saas
      `20261103110000_managers_delete_visitors.sql`). Offering it needs the button
      hidden on another branch's visitor, and `deleteVisitor` to treat zero rows
      deleted as a refusal: a filtered DELETE returns success, not `42501`.

<!-- Format: - [ ] **YYYY-MM-DD** What was found and what to do about it -->

- [ ] **2026-12-10** `AsyncValueView` still spins through Riverpod's automatic retries (about
      40 s) before showing a refusal; `AsyncListView` now shows it at once. Give it the same
      `retrying` rule, or turn retry off for refusals app-wide.

- [x] **2026-12-10** Polish pass on Members, Visitors, Check-in, Collection, Reports and the
      shell (`features/common/motion.dart`, `skeleton.dart`, `list_kit.dart`). `flutter analyze`
      clean; **tests not run and nothing seen on a device**.
- [x] **2026-12-10** `CheckInSearch.search` has no request ordering: a slow answer for an
      earlier keystroke can overwrite a later one. Drop answers that are not for the latest term.
- [x] **2026-10-07** (green again at the 2.0 baseline, 2026-12-10; for its expected state now see "2.0 testing phase") `test/features/staff/staff_capabilities_test.dart` "owner: manager capability, widened to every branch" fails (expected vs actual capability set); not touched by the Settings/More redesign, likely a concurrent edit to `staff_capabilities.dart`. Check which side is stale.
- [ ] **2026-09-12** Two deliberate deviations from the console in the
      notification settings, both recorded so a reviewer does not read them as
      drift. (1) The dues rule's minimum amount is capped at 10,000,000
      **paisa** (Rs 100,000) where the console caps its *rupee* input at
      10,000,000 -- the console's ceiling is a hundred times larger than any
      gym's dues and is almost certainly a units slip upstream. (2) The Send
      test body is generic where the console interpolates the gym's name: the
      claims on this app's token carry `org_id` and no org name, and fetching
      one to write a test message is not worth a round trip. Both want a
      decision rather than a fix.

- [x] **2026-09-12** Review of the notification port found six real defects,
      all fixed with a regression test each. Worth keeping because four of them
      are shapes that will recur: (1) **postgrest-dart's `.order()` defaults to
      *descending***, where supabase-js and PostgREST default to ascending --
      the rules list rendered upside-down, and the same bare `.order()` was
      already reversing the member list (Z-A), the plan catalog and the branch
      list. Every `.order()` in `lib/data/` is now explicit. (2) **A write
      notifier nobody watches is auto-disposed after one frame**, so an RPC
      that outlives a frame resumed on a dead `Ref`: Send again, Cancel and the
      one-tap visitor welcome all performed the write and then told the desk
      nothing -- or told them "nothing was saved" about a write that happened.
      Both notifiers are now `keepAlive`. (3) **`invalidateSelf` blanks the
      list**, because `AsyncValueView` renders a spinner for an `AsyncLoading`
      that carries a value; the eight-second poll was throwing a scrolled
      reader back to the top. `refresh()` now re-reads every loaded page in one
      widened request and writes the state directly. (4) **`loadMore` had no
      generation guard**, so a page in flight when a filter changed was
      appended to the new list. (5) The log's first query was fetched before
      the branch scope reached the filter. (6) The search field's clear button
      was rebuilt off the wrong thing.

- [ ] **2026-09-12** Two deliberate divergences from the console, recorded so
      they read as decisions rather than drift. (1) Switching a gateway away
      from "Another gateway" **clears** the stored `endpoint_url`; the console
      preserves it behind a hidden input. An address belonging to a gateway the
      gym no longer uses is not worth carrying, but the two clients do leave
      different rows behind. (2) The template editor writes `is_active: true`
      and `updated_by` on every save, matching the console -- that one was a
      divergence and is now fixed; noted here because the upsert's
      "only the keys you send" behaviour is the trap underneath it.

- [ ] **2026-09-12** The delivery log cannot name who pressed Send.
      `notification_messages.created_by` is a staff id and there is no staff
      repository in `lib/data/` -- `current_staff()` answers only for the
      signed-in person, so there is nothing that turns another staff id into a
      name. `NotificationTile` takes a `senderName` and is passed null, with a
      `TODO(notifications)` at the call site. The console shows the name, so
      this is a real parity gap rather than a deliberate simplification. It
      wants a `lib/data/staff/` repository over a staff-name read that RLS
      already allows (`is_org_member(org_id) and jwt_is_staff()`), which is the
      same thing a future staff-administration screen would need.

- [ ] **2026-09-12** `package:fake_async` is in `pubspec.lock` only as a
      transitive dependency of `flutter_test`, so importing it trips
      `depend_on_referenced_packages` and `flutter analyze` is a merge gate. The
      live-refresh tests inject the clock instead
      (`notificationPollIntervalProvider` / `notificationPollGiveUpProvider`,
      overridden to milliseconds). That is arguably the better test anyway, but
      if a later timer test wants real fake-async, the fix is one line in
      `dev_dependencies`.

- [x] **2026-09-05** `path_provider_foundation` >= 2.5.0 pulls `objective_c`, whose native build hooks make `dart compile aot-snapshot` fail — which is how both `build_runner` and `custom_lint` compile their entrypoints, so codegen and linting broke outright. Pinned to 2.4.1 in `dependency_overrides` with the reason in a comment. Revisit once the Flutter/Dart toolchain supports build hooks in `dart compile`.
- [x] **2026-09-05** Android `compileSdk`/`targetSdk` pinned to 36 in `android/app/build.gradle.kts`. Flutter 3.38 defaults to 37, which only ships as the preview platform `android-37.0`; AGP looks up the exact hash string `android-37` and the build fails. Unpin once a stable 37 platform is installable.
- [ ] **2026-09-05** No IANA timezone database is in the stack, so `lib/domain/format/dates.dart` models org timezones as fixed UTC offsets (`Asia/Kathmandu` = +05:45, exact — Nepal has no DST). Adding a DST-observing org later means adding the `timezone` package to `PLANNING.md` §2 first.
- [x] **2026-09-05** Date-only Postgres columns (`joined_on`, `left_on`, `date_of_birth`, `start_date`, `end_date`, `issued_on`) are modelled as `DateTime`; `toJson` writes a full ISO timestamp. Harmless while these are read-only, but needs a date-only converter before the app ever writes one. — Closed 2026-09-09: `PlainDateConverter` now covers `memberships.start_date`/`end_date`/`frozen_on` and `invoices.issued_on` as well as the member columns, and every date-only RPC argument goes over the wire through `plainDateToWire`.
- [ ] **2026-09-05** `Override` is not exported by flutter_riverpod 3.1.0, so test override lists must stay untyped literals. Remove the workaround if a later riverpod re-exports it.
- [ ] **2026-09-05** Auth deep link redirect `com.gymtross.app://login-callback` (see README.md "Deep links", `lib/supabase/auth_deep_links.dart`) needs to be added to the Supabase dashboard's Auth → URL Configuration → Redirect URLs allow-list for project `hefptanjhwxcuhikuhwd`. Cannot be done from this machine — the Supabase CLI is not logged in. Until someone with dashboard access adds it, invite/recovery emails will not open this app; treat the platform-side wiring as unverified end-to-end until confirmed.
- [x] **2026-09-09** `PaymentKind` in `lib/domain/enums/postgres_enums.dart` is missing `reversal`. The live `public.payment_kind` enum is `{payment, refund, reversal}` — `reverse_payment` has inserted rows with that kind since `20260907120500_reverse_payment.sql`. Any `payments` row or `daily_collection` row carrying it throws out of `fromJson`, so `PaymentsRepository.listPaymentsForMember` and `dailyCollection` fail outright for an org that has ever reversed an entry. Add the value (`@JsonValue('reversal') reversal('reversal')`) and a case for it wherever the kind is rendered. Not fixed here because `lib/domain/**` was out of scope for the data-layer task. — Fixed 2026-09-09. The more useful half is why it survived: the enum's round-trip test asserted the list `['payment', 'refund']`, which is the values the enum happened to have rather than the values `public.payment_kind` declares, so the test passed for two days while the app could not read its own data. It now checks the set both ways.
- [ ] **2026-09-09** The console's `setMemberLeft` (`logfitness_saas/lib/db/memberships.ts`) passes two arguments, but the live `set_member_left` takes three: `p_member_id, p_reason, p_left_on date`. The console can therefore only ever record a departure as the org's today. Mobile passes the third argument optionally; the console should too, or the argument should be dropped upstream.
- [ ] **2026-09-09** `daily_collection` and `arrears_report` return `TABLE(...)`, but the console's `dailyCollection`/`arrearsReport` return the generated `Json` type with no row model. Mobile models them (`DailyCollectionRow`, `ArrearsRow` in `lib/data/payments/payment_rpc_results.dart`); `arrears_report.bucket` is plain `text` from the function, not a Postgres enum, so it is carried as a `String` on both sides.
- [ ] **2026-09-09** `register_member`'s `hint` (`'member'` or `'sale'`, which half of the transaction refused) is not surfaced by PostgREST on a `PostgrestException`, so the Flutter caller cannot land the error on the right form field the way the console's Server Action does. Either move the discriminator into the message text upstream, or accept that mobile shows one combined error.

- [x] **2026-09-09** The branch switcher can only show ids. Claims carry `branch_ids[]` and nothing else, and there is no `branches` repository in this app, so `branchNamesProvider` (`lib/features/staff/branch_scope.dart`) resolves to an empty map and the switcher degrades to `Branch 3f2504e0`. Back it with a `lib/data/branches/` repository mirroring the console's `lib/db/branches.ts` and the switcher needs no other change. An owner's claim is empty by design (empty `branch_ids` means the whole org to the RLS policies), so that repository is also the only way an owner ever gets a *per-branch* option rather than "All branches". — Closed: `lib/data/branches/` landed with sub-project C and `branchNamesProvider` resolves through it.
- [x] **2026-09-09** `lib/features/members/member_lookup_panel.dart` renders its error state as `Text('Lookup failed: $error')` — the exact shape `AppFailure` and `FailureView` exist to prevent, since a `42501` refusal there is indistinguishable from any other error and carries no distinct treatment. Fixed 2026-09-09 rather than deferred to sub-project C: the panel is mounted as the Members destination today, so it was the one live screen in the app that could show a refusal as an unreadable `toString()`. It now renders through `AsyncValueView`. Still open there: the row renders `member.status.wire`, the raw enum value, where the console shows a label — that wants a `MemberStatusBadge` alongside the visitor one, in sub-project C.

- [x] **2026-09-10** There is no attendance data layer. `lib/data/` has
      members, memberships, payments, plans, branches and visitors, and nothing
      that reads `attendance`; the console's `listAttendanceForMember` and
      `AttendanceDetailRow` have no Dart counterpart. The member profile's
      fourth tab therefore says attendance is not available yet rather than
      rendering an empty list, because an empty tab reads as "never checked in"
      -- a different claim entirely. Wants `lib/data/attendance/` before the
      check-in work in Phase 4. — Closed by `ebe9cc7`: `lib/data/attendance/`
      ships the repository, `AttendanceDetail` and the check-in RPC results,
      and the fourth tab renders real visits. The stub's doc comment outlived
      the stub by a day and was corrected 2026-09-11.

- [x] **2026-09-11** An owner could not sell anything from the app. `branchOptionsProvider`
      (`lib/features/staff/branch_scope.dart`) returned the `branch_ids[]` claim verbatim, and
      an owner's is *empty* because empty means "the whole org" to the RLS policies. With no
      options, the register form never resolved a home branch, so it queried no plans and the
      Plan dropdown was empty with no error — and submitting refused with "this session has no
      branch". Fixed by mirroring the console's `resolveBranchScope` (`lib/scope.ts`): an
      org-wide session is offered every branch it can read, from `branchesProvider`; everyone
      else keeps the claim, and never touches that read.
- [x] **2026-09-11** Every discounted sale from the app was rejected by the database.
      `register_member` and `renew_membership` have required a discount reason since
      `20260910130100_discount_reason_rpcs.sql` (`check_violation` without one), and neither
      Flutter repository sent `p_discount_reason`/`p_discount_note`. Both now do, and both
      screens ask for the reason — and the free-text note when it is `other` — exactly when a
      discount is present, the way `member-sale-fields.tsx` does.
- [x] **2026-09-11** The sale forms had no paid/part/unpaid choice, so the quickest path
      through them (type the price, tap Register) recorded a payment that may never have
      happened — the defect the console fixed with `PaymentStatusChoice`. Ported as
      `lib/features/common/payment_status_choice.dart`, with the console's amount behaviour:
      full refills and locks the amount, unpaid clears it and raises the invoice in full, part
      leaves it to the cashier. The transaction reference is now required only when the rail
      is not cash *and* money actually moved.
- [x] **2026-09-11** `DropdownButtonFormField` replaced by `PickerField`
      (`lib/features/common/picker_field.dart`) on the register and renew forms. The Material
      dropdown's overlay covered most of the form with an unlabelled, edge-to-edge list with
      no mark on the current value; the sheet says what it is asking, marks the selection, and
      has room for the plan's term and price beside its name.
- [x] **2026-09-11** The joining-fee waiver the console prints on a sale had no counterpart
      here, because it needs the org's list fee and this app had no query for it. Added
      `lib/data/orgs/` (mirroring `lib/db/orgs.ts`) and `signupFeeSplit` in
      `lib/domain/format/plan_pricing.dart`; both sale summaries show the charged fee and the
      waived memo. The read degrades to zero, so a sale never waits on it.
- [x] **2026-09-11** `Form.validate()` only reaches *mounted* fields, and both sale forms are
      `ListView`s, which do not build what is off screen — so scrolling down to the submit
      button can unmount the field being validated. A discount with no reason passed
      validation that way and was refused by Postgres instead, reaching the desk as a failed
      registration rather than a missing answer. Both screens now check the sale's invariants
      in `_submit` (`_saleGap`), independently of what happens to be on screen. Anything else
      that relies on a validator in a long scrolling form has the same hole.

- [ ] **2026-12-10** The shared empty and failure states overflow a short phone, and the
      Members screen shows them. At 320 px wide the empty state's `Column`
      (`async_value_view.dart:56`) overflows by 82 px on a 568 px-tall screen, 10 px at 640 px,
      and 122 px at 1.6x text on 720 px; the failure card's `Column` (`failure_view.dart:109`)
      overflows by 18 px at 568 px. Both are non-scrolling `Column`s inside a bounded body.
      Found while testing the side menu (Task 2.0) at 320 px; the shell tests use a 320x720
      surface to avoid it. Fix by letting those states scroll (a `LayoutBuilder` +
      `SingleChildScrollView`, centred), then check every other `AsyncValueView` screen at
      320x568.

## Discovered — audit fixes (2026-09-05)

- [x] **2026-09-05** Adversarial audit of Phases 0–2 found six real defects; all fixed and covered by tests. In this repo: `/set-password` was exempt from the redirect guard unconditionally (a linked member was stranded there forever, and nothing ever navigated *to* it, so an invited member could be linked without ever setting a password); an error out of `principalProvider` — an unrecognised `staff_role` throws by design — rendered a blank splash with no way out; `PendingRefresh` routed into a shell whose stale token would have made every RLS-scoped read come back empty, with no refresh actually triggered; and `AppClaims` read a malformed claim set as "not linked yet", hiding a backend regression behind a friendly screen.
- [x] **2026-09-05** Backend fixes (in `logfitness_saas`): the member-photos storage policy still tested `is_org_member()` alone, so any member could download every other member's photo; `link_member_account()` did not check `email_confirmed_at`, so signing up with a member's address was enough to claim their record; `push-fanout` only branch-scoped the `branch_id` target, letting a single-branch front desk push arbitrary content to the whole chain; and `book_class_session` skipped `has_branch_access()` and accepted members whose derived status was `left` or whose session pack was spent.

- [ ] **2026-09-09** Sub-project B had never been run on a device.
      **Partly closed 2026-09-11: it runs.** `flutter run` on an iPhone 17 Pro
      simulator (iOS 26.2), `--dart-define-from-file=env/local.json`, Xcode
      build 43.8s, no errors; Supabase init completed and a session restored
      from secure storage, so it came up signed in as the seeded owner without
      a password being needed after all.
      **Seen working against live data:** the staff shell and its bottom nav;
      the check-in screen with its search and Scan FAB; the visitor log — 6 real
      walk-ins, "Needs a call" selected by default, filter chips, the count
      line, and `visited_on` rendering as the right calendar day; the member
      list — 24 members, the status-count strip (19 active / 5 expired / 10 with
      dues), NPR with Indian grouping, "Starts later" for `upcoming` (the
      console's word, so the label parity holds), and avatars falling back to
      initials. Two destinations with FABs coexisted with no hero assert, which
      is the shell fix holding.
      **Still unverified, and it is a lot:** every write path (nothing was
      logged, registered, paid or checked in), member detail and its five tabs,
      a real photo rendering through a signed URL (only one member in the org
      has one), and every role other than owner — the manager, front desk and
      trainer seed rows are `invited` with no auth user, so their shells cannot
      be reached at all. The front-desk gate changed on 2026-09-11 is therefore
      still untested on a device.
      **Why it stopped there:** driving the simulator needed hand-rolled
      coordinate mapping (`cliclick` plus an AppleScript window-geometry read).
      Bottom-nav taps worked; row taps and text entry did not land reliably.
      Going further wants a real driver — `integration_test` + `flutter drive`
      — which is its own task and is not in the stack table yet.
- [ ] **2026-09-09** `build_runner` in this repo takes **450-900s from a cold
      cache** and 4s warm. Two things made it worse and are worth knowing
      before someone concludes the toolchain is broken: agent worktrees created
      under `.claude/worktrees/` sit *inside* the package root, so the builder
      globs a full copy of the project per worktree; and killing a run
      mid-AOT leaves the build script to recompile from scratch next time. The
      worktree directory is now gitignored and removed. If it is slow again,
      check for nested checkouts before deleting `.dart_tool/build`.
- [x] **2026-09-09** The register screen's payment-method dropdown renders
      `PaymentMethod.wire` -- `esewa`, `fonepay` -- rather than display names.
      The console has proper labels. Wants the same treatment the visitor
      labels got (`visitor_labels.dart`, pinned to the console's wording by a
      test), extended to payment methods, member status and membership status,
      in sub-project C. Done 2026-09-10: `lib/features/members/member_labels.dart`
      covers member status, membership status, payment method, payment kind,
      invoice status and plan type, each pinned across the *whole* enum by
      `test/features/members/member_labels_test.dart`. The lookup panel's
      `member.status.wire` went with it.
- [ ] **2026-09-09** A member registered on either surface always starts opted
      **in** to automated messages, and nothing at the point of registration can
      change that. Closed on the edit side (`member_edit_screen.dart` carries
      the switch, and `updateMember` requires the argument rather than
      defaulting it). Still open at registration, and **checked 2026-09-11: the
      web console is identical** -- `components/members/member-form.tsx` renders
      the consent checkbox inside a `{member ? ...}` branch, so it appears only
      when editing, and `register_member` has no `p_notifications_opt_out`
      argument to carry it anyway. So this is a product gap on both surfaces,
      not a mobile parity gap, and fixing it only here would make the two
      disagree. The real fix is upstream: add the argument to the RPC (logged in
      `../logfitness_saas/TASKS.md`), then offer it on both forms. Until then,
      consent is collected after the fact, on the first edit.

- [x] **2026-09-10** (resolved: front desk has `recordDeparture`, and date changes have their own `adjustMembership`) Two role gates in the mobile lifecycle panel are stricter
      than the console's and want a deliberate decision rather than drift.
      `staff_capabilities.dart` has no capability for *adjust membership dates*,
      so it was gated on `manageMembers` (manager and up), matching the
      console's own owner/manager gate -- free days are money. But the console
      lets a **front desk** mark a member as left, where our capability doc
      binds `set_member_left` to manager and up, so mobile is the more
      restrictive of the two. Pick one and make both surfaces agree.
- [ ] **2026-09-10** The staff shell mounts sibling `Scaffold`s, so every
      screen with a floating action button needs an explicit `heroTag` or
      Flutter asserts "multiple heroes share the same tag" -- and it throws in
      the running app, not only under test. Three screens hit it independently
      (check-in, the visitor log, the member list) and each was fixed at the
      call site. The shell-level fix is the real one.
- [ ] **2026-09-10** `AsyncValueView` has no way to pass an `icon` through to
      its `EmptyView`, so every empty state it renders is
      `Icons.inbox_outlined` unless the caller builds `EmptyView` by hand.
      Cosmetic, and easy.
- [ ] **2026-09-10** The renewal screen restates `renew_membership`'s
      `starts_on` logic in Dart to project the new period before it is written.
      It can disagree with the database when the device's date differs from
      `org_today`. It is labelled a projection on screen rather than hidden, but
      a `preview_renewal` RPC upstream would remove the duplication -- worth a
      `../logfitness_saas/TASKS.md` entry if it should go.
- [ ] **2026-09-10** `PaymentsRepository.listInvoicesForMember` and
      `MembershipsRepository.listInvoicesForMember` are byte-identical. The
      duplication is deliberate upstream and the comments say so, but two
      providers reading two copies can diverge later.
- [x] **2026-09-10** Member photos are still not rendered or captured anywhere.
      The console mints signed URLs (`memberPhotoUrls`) and there is no Dart
      equivalent of its `lib/db/photos`. Sub-project F shipped edit, archive,
      restore and invite **without** the photo half; capture at registration was
      deferred by an explicit decision, but display was not -- a member list
      with no faces is a worse check-in surface than the console's.
      — Closed 2026-09-11, display first. `lib/data/photos/` mirrors the
      console's module; the member list signs one batch of URLs per page rather
      than one request per row; the detail header and the check-in rows carry a
      face. Every failure along the way -- no photo, an expired signature, a
      dead network, a missing object -- lands on initials, because a face is
      worth having and never worth a broken screen.
      Capture followed, on the **edit** screen only and uploading the moment a
      photo is picked. The member already exists there, so a failed upload costs
      the photo and nothing else -- the same reasoning that kept capture out of
      registration. Needed `image_picker`, recorded in PLANNING §2 before
      pubspec as that file requires, with the reason it is downscaled on pick
      (the bucket caps an object at 5 MB and a phone camera clears that
      unaided). The iOS camera usage string was widened: it claimed the camera
      was for QR scanning only, which stopped being true here, and a purpose
      string that does not match what the app does is what App Review rejects.
      **Registration still takes no photo, deliberately.**

- [x] **2026-09-11** `arrears_screen.dart` was complete, tested and reachable
      from nothing: the Reports destination in `staff_destinations.dart` still
      carried `builder: null`, so managers and owners got
      `StaffPlaceholderScreen` over a finished screen. Wired 2026-09-11. Worth
      a habit rather than a fix — the destination table is the one place a
      screen becomes reachable, and a sub-project that builds a screen without
      touching it produces exactly this.

- [ ] **2026-09-11** `TASKS.md` drifted badly enough to be misleading: Phases 4
      and 5 read as 0/9 and 2/8 when the code had 8/9 and 8/8, sub-project F
      claimed photo work that does not exist, and three Discovered items
      described problems already fixed. Everything above is now ticked against
      the code. The rule that failed is the one at the top of this file --
      "mark tasks `[x]` the moment they are done" -- and it failed because the
      parity sub-projects each had their own plan and ticked *that*. A
      sub-project that crosses a phase should tick the phase too.

- [ ] **2026-09-11** The extended FAB occludes the status-and-money column of
      whatever row it floats over. Bottom padding was added to both lists on
      2026-09-11 and that fixes only the **last** row at full scroll; mid-list,
      "Register" still covers a member's status badge, dues and end date, and
      "Log walk-in" covers a visitor's status. Confirmed on a simulator, not
      inferred. The right-hand column is what a desk reads, so this is a
      legibility problem rather than a cosmetic one.
      Three ways out, none free: shrink to a circular FAB (less occlusion, but
      loses the label, which the design context argues against for a
      not-tech-sophisticated audience); move the action into the app bar (zero
      occlusion, worse one-handed reach at a counter); or dock a full-width
      button above the navigation bar (occludes nothing because the list pads
      for it, stays thumb-reachable, costs ~64px of list height permanently).
      The docked bar is the one to try first. Needs a decision, not a default.

## 2.0 parity programme (decided 2026-12-10)

Plan: `docs/superpowers/plans/2026-12-10-gym-tross-parity.md`. One release,
version 2.0.0, at the very end (Task 7.1); every earlier task is commit-only.
Work is on branch `feat/v2`.

- [x] **0.1 New notification enum values + tolerant decoding.** `pin_reset`,
      `app_invite`, `app_invite_ios`, `app_invite_android` added to
      `NotificationEvent` and `device_sim` to `NotificationProviderKind`; both
      enums gain a read-only `unknown`, and every notification model field
      decodes an unrecognised value to it (`@JsonKey(unknownEnumValue: …)`), so
      the delivery log renders the row as "Other" instead of "Something went
      wrong". `unknown.toDb()` throws; the filter sheet and template list leave it
      out, and a reminder rule for an unknown event is listed under "Other" with
      its toggle, as in the console. Production already held 126 `device_sim`, 69
      `app_invite`, 1 `app_invite_android` and 1 `pin_reset` rows, so the log
      was unreadable for any owner whose gym had sent one. The three invite
      wordings join `kEditableTemplateEvents`, as in the console. PLANNING.md
      §3/§5 record the exception to "unknown fails loudly".
- [x] **2.0 Side menu (drawer) navigation.** A top-left menu button opens a Material 3
      `NavigationDrawer` (`staff_drawer.dart`) listing every destination the role is offered,
      grouped Front desk / Reports and messages / Account, with the gym name, signed-in staff
      name and role, and the branch switcher in its header and Sign out pinned at the bottom.
      Choosing an item closes the menu, then shows that screen. The bottom bar keeps the first
      four visible destinations (same tabs as before; Check-in is menu-only by ordering) and
      the "More" sheet and `alwaysOverflow` are gone; the bar is not drawn on a menu-only
      screen because `NavigationBar` cannot show "nothing selected". `StaffDestination.badge`
      (`int? Function(WidgetRef)`) puts a count on the destination's icon in the menu and the
      bar. `activeStaffDestinationProvider` / `isStaffDestinationActive`
      (`active_staff_destination.dart`) say which destination is on screen, for polling screens
      to gate their 45 s timers on. Branch switcher and Sign out moved out of the app bar; the
      app bar's subtitle now names the branch scope ("All my branches", a branch name) when
      there is more than one branch to choose from, followed by the role. The menu button
      carries a dot when a destination the bar is not showing has a count.
- [x] **2.2 Check-out is a setting (`track_check_out`).** The owner's "Record when
      members leave (check-out)" switch is in Preferences (label and help text
      word for word from the console; `set_org_setting`, owner only). A missing
      value is OFF, and only a stored `true` turns it on (`trackCheckOutFromSettings`,
      `OrgsRepository.getTrackCheckOut`, `trackCheckOutProvider`; saving
      Preferences re-reads it). The member profile's Attendance tab says "still
      inside" (the console's Out/Duration "In the gym") only when the setting is
      on, and the Check-in screen's "In the gym now" roster with its Check out
      buttons (built in the same task, see the next item) appear only then.
- [x] **Discovered (Task 2.2): the check-out surfaces the console gates did not exist
      here; built, gated on `trackCheckOutProvider` (owner ruling 2026-12-10: full
      parity).** The Check-in screen gains the console's "In the gym now": heading
      and count, "Not yet checked out", and the roster newest first ("{code} · in
      for 1 hr 15 min · since 06:30", "NPR 1,500 due"), each row with a Check out
      button ("Saving..." while it runs; "They were already checked out." and any
      database refusal show under that row). It reads `in_gym_now` through the new
      `InGymRow` model (the RPC is not `attendance_detail`: `attendance_id`,
      `minutes_in`; the old `inGymNow` decoded it as `AttendanceDetail`, which could
      not have worked) and is scoped by `branchScopeProvider.effectiveBranchIds`.
      Off: not shown and not even queried. Check out refuses with "Check-out is turned
      off for this gym." when the setting is off, and re-reads the roster and the
      member's visits. Pull to refresh, and a check-in (desk or scan) puts the person
      on the list. The member Attendance tab shows "out HH:mm" and the stay
      ("1 hr 15 min") on a closed visit, and "still inside" on an open one, when on.
      The console has no Check out anywhere but this roster, so the member profile
      has none. Not built: the console's "Latest check-ins" log table and its history
      page (this app has no attendance log screen); when one is built it takes the
      Out column from `trackCheckOutProvider` and `formatMinutesIn`.
- [x] **Task 6.1 — Drop the member side of Gym Tross completely** (member-app TASKS
      "Gym Tross cleanup"). Deleted `lib/features/member/**`, the `/member` route,
      `current_member`, the member QR mint, and the member class-booking data layer;
      `qr_flutter` dropped from `pubspec.yaml`. A non-staff session (member claims, or no
      staff row for the email after `link_staff_account()`) is signed out with "Gym Tross is
      for gym staff. Members, use the LOG Fitness app." The `/link` step now calls
      `link_staff_account()`, as the console's `/auth/link` route does. No version bump
      (single 2.0.0 release at the end).
- [x] **Task 6.2 — Adjust price** (open since 2026-09-20; console TASKS
      "Flutter app has no Adjust price"). `adjust_membership_discount` is
      mirrored one-for-one: `MembershipsRepository.adjustMembershipDiscount`,
      `AdjustMembershipDiscountResult`, `MembershipActions.adjustDiscount`, and
      an **Adjust price** tile on the member's Actions tab (new
      `adjust_price_dialog.dart`). Offered to owner and manager
      (`StaffCapability.manageMembers`, the console's `canAdjustSale`) for the
      current membership's own invoice, and not for a cancelled membership, a
      void invoice or one already discounted to nothing. The desk types the
      price agreed; the discount sent is the subtotal minus it. "A price can
      only come down" and "already been collected, refund the difference first"
      are stated before the call and disable the button; the RPC's own
      `check_violation` sentences reach the screen as written, and its `42501`
      shows as a refusal (the app-wide `mapError` sentence, not the RPC's own
      "Only an owner or the branch manager can change a price"). Success reads the invoice back ("Invoice INV-… is now NPR …")
      with a Print invoice action. `MemberDetailScreen` now passes the member's
      invoices to the panel and re-reads them after a change.
- [x] **Task 3.3 — Staff administration (invite, status, role and branch assignment).**
      Owner decision 2026-12-10: staff administration moves into the app (CLAUDE.md
      "Scope discipline", PLANNING.md updated; creating branches stays console-only).
      Account -> Staff (drawer-only, `manageStaff`: owner and manager) lists every
      colleague; a record shows details plus Edit (role and branches,
      `staff_assignment_sheet.dart`) and Deactivate / Reactivate. Invite
      (`invite_staff_sheet.dart`) is an RLS insert into `staff` (`status: invited`,
      `invited_by`) then the `staff_invite` email through `enqueue_notification` with
      dedupe key `staff_invite:<id>`, reading the message back to choose between the
      console's two success sentences. `StaffRepository` mirrors `lib/db/staff.ts` plus the
      writes of `actions.ts`; `staff_admin_controller.dart` ports the actions' checks and
      copy; `staff_form.dart` ports `inviteStaffSchema` and `assignableRoles()`. Never
      writes `staff.auth_user_id`. Differences from the console: status and assignment
      writes chain `.select('id')` (zero rows is "could not be updated", not success)
      instead of the console's redundant `org_id` filter.
- [x] **Task 3.2 — Staff door cards + staff attendance** (on the staff record, no second
      staff screen). Details tab: "Last clock-in" (`staff_attendance_summary`) and "Door
      card" (`staff_cards` with the assigner embed; Assign / Replace through
      `staff_card_sheet.dart`, which mirrors `member_card_sheet.dart` and reuses
      `unassignedCardScansProvider`; Revoke with a required reason). Attendance tab:
      `staff_attendance_detail` for a date window (default last 30 days, range picker),
      25 a page, with the console's "worked N days, H h M min" sentence and the
      forgotten-clock-out note. `StaffCardsRepository` / `StaffAttendanceRepository` mirror
      `lib/db/staff-cards.ts` / `staff-attendance.ts` (console names
      `getStaffAttendanceSummary`, `listStaffAttendance`). New capability
      `manageStaffCards` (owner, manager; RLS predicate in its doc comment); who may card
      whom is the console page's `canManageCard`. Not ported: the console's Check-ins,
      Payments and Trainer tabs, and its filtering of scans already live for someone (the
      RPC refuses those with its own sentence).
- [x] **Task 3.4 (app half) — Staff password reset.** "Reset password" (or "Activate" for
      an invited row) on the staff record, for rows `assignableRoles()` covers, opens
      `reset_password_sheet.dart` (console copy; password typed twice and compared
      locally). `StaffRepository.resetStaffPassword` calls
      `functions.invoke('staff-password-reset', {staff_id, password})` and shows the
      response's `message`; `linked_reset_email_sent` adds "The password you typed was not
      applied." Failures use the function's JSON `error` as written; a 404 with no `error`
      (function not deployed), or no connection, reads "Password resets are not available
      yet. Use the web console." The password is never kept, logged or echoed.
      The function is deployed (ACTIVE) and the `auth_user_id` lock is applied; the
      "not available yet" sentence stays as the fallback for a gateway 404 or no connection.
- [x] **Staff admin follows per-gym roles (saas `feat/staff-permissions`, live 2026-12-10).**
      The invite and edit role pickers offer the gym's `staff_roles` (built-in under
      "Default roles", custom under "Custom roles" with their base role), filtered by
      `assignableRoles()` on each role's base role, and write `role_id` with its base
      `role`; the picked role is read back first (the console's `resolvePickedRole`:
      gone / changed / above the ceiling are refused next to the field). The staff list
      and record show the role's name (a row with no `role_id` sits on the built-in role
      for its base role). `guardStaffWrite` keeps the staff guard triggers' `42501`
      sentences ("You do not have permission to add staff.") as written; RLS's own
      `42501` keeps the generic refusal. Still gated on `manageStaff`, not
      `get_my_permissions()`.
- [x] **Task 3.5 — App-wide per-person permissions.** `PermissionsRepository.getMyPermissions`
      (the console's `getMyPermissions`: `get_my_permissions()`, unknown keys dropped;
      `PermissionKey` mirrors `PERMISSION_KEYS`) feeds `staffPermissionsProvider`, which
      reads on sign-in and whenever the token's staff identity (staff, gym, role,
      branches) changes, and again on app resume and when the side menu opens.
      `staffCapabilitiesProvider` is now the role map with every capability whose keys
      (`permissionsFor`, transcribed from the console's `requirePermission` /
      `perms.includes` on the matching page or action) are not all held taken away:
      permissions only narrow. Unknown (loading, failed, or a token without staff
      claims) falls back to the role map; a failed re-read keeps the last set. New
      capabilities split actions the console keys differently (`editMembers`,
      `issueMemberCards`, `adjustMembership`, `reversePayment`, `workVisitorCallbacks`,
      `deleteVisitor`, `editStaff`, `replyFromPhone`, `viewCheckIns`, `viewBranchList`,
      `manageRoles`), each granted to exactly the roles that had the action. Gated
      beyond the destinations: Edit details / Add member / Convert to member, member
      card, adjust and reverse, visitor Arrived / message / delete, request Renew /
      Mark done / Reject and PIN actions, phone composer and New message, staff Invite /
      Edit / Reset password / door card, the log's Send new PIN / Send new invite, and
      every "open member" link (`members.view`). The `staff-password-reset` 403 for a
      role without `staff.edit` is shown as written. Tests not written yet (owner:
      testing comes later).
- [x] **Task 3.6 — Users & Roles editor.** Account -> Staff is now the console's Users &
      Roles as two tabs, Roles and Staff (opens on Roles for `roles.manage`, else Staff).
      Roles lists "Default roles" and "Custom roles" (colour, Default badge, "Based on …
      · N permissions", description, active head count); tapping opens
      `role_editor_screen.dart` (console copy: name, description, base role fixed once
      it exists and never Owner for a new role, colour, permissions grouped by
      `permissions.grp` with "Select all"/"Clear", capped by `allowed_roles` ("Not
      available to …") and the owner-pinned keys ("Owners always keep this")), read-only
      without `roles.manage`. Save is `save_staff_role`; delete is the console's
      read-first delete with its confirmation (holders move to the built-in role). Same
      sentences; a duplicate name is "A role with that name already exists.", other
      refusals are the database's own. `StaffRolesRepository` mirrors the console page's
      reads (catalogue, roles, role permissions, staff counts). Tests not written yet.
- [x] **2.1 Freeze: 7-day cap, plan perk, on/off switch, resume date.** A freeze
      is booked for `min(7, the plan's free freeze days)` from the gym's today
      (`todayInOrgTimezone()`, never the device date) and sent as
      `p_frozen_until`; the sheet previews "Active again …" and the end date
      moving, with the console's note presets. The Freeze tile on the Actions
      tab is driven by `member_overview.freeze_available` and, when it cannot be
      used, says why in the console's `freezeLine()` words ("Turned off", "Not on
      this plan", "Used: …", "N days, once it starts"); a running freeze shows
      "Frozen N days, M left" and "Resumes …". New Freezes tab on the member
      profile (`membership_freezes`). Plan form gains "Free freeze days" (0–30,
      time plans only); Preferences gains the owner's "Allow freezing
      memberships" switch (`freeze_enabled` via `set_org_setting`, missing key =
      on). The member list rows have no Freeze action in this app (only SMS), so
      there was no row menu to gate. The Actions tab now acts on the member's
      `current_membership_id` (the row the header and `freeze_available` describe)
      rather than the newest membership row, so Cancel, Adjust dates and
      Unfreeze follow it too. The plans list's "N-day freeze"
      column is not done: see the Discovered item below.
- [ ] **Discovered (Task 2.1): show each plan's freeze length on the plans list and
      the renew picker.** The console prints `planFreeze(plan)`
      (`lib/plan-pricing.ts`: `min(7, freeze_days)` as "N-day freeze" for a time
      plan, nothing otherwise) in a column of its plans table (`--` when none) and
      after the plan name in the renew form's picker (` · N-day freeze`).
      `plans_screen.dart` and the renew plan picker show neither, so an owner has
      to open a plan to see whether it can be frozen, and the desk cannot tell at
      the counter what a plan includes. The plan form already carries the field
      (Task 2.1). Left out of 2.1 because the brief named only the form and the
      fees-catalogue branch was editing the same screen.

- [x] **2.4 Visit requests from the member app.** `Visitor` gains `source`
      (`'desk'`/`'app'`, a string so an unknown value still renders) and
      `arrivedAt`. `VisitorsRepository` gains `markVisitorArrived`
      (`mark_visitor_arrived`; the `42501` branch refusal keeps the database's
      own sentence), `countNewAppBookings` and `listAppBookingHints`, and the
      list filter gains `source` with the console's sort (waiting first, soonest
      day first). The log shows an "App" mark, "Wants to visit {date}" /
      "Wanted to visit {date}", "Matches member M00xxx" / "Visited before", an
      Arrived button (owner/manager/front desk) and a "From app" chip carrying
      the new-booking count; the detail screen has Arrived too. An app booking
      that has not arrived offers **no** welcome SMS and no message sheet
      (`visitor_message_target` refuses it since `20261207100300`). The log
      re-reads itself every 45 s while open. `newAppBookingsCountProvider` is
      the hook for the Visitors badge in the side menu (not wired: that is the
      drawer task).
- [x] **Task 5.3 — Phone inbox: SIM SMS conversations, thread, reply, calls, opt-outs.**
      A "Phone" entry in the side menu (owner and manager, `StaffCapability.usePhone`; drawer
      only, by ordering) opens the gym SIM as a phone: Messages (conversation list, search on
      submit, New message), Calls (the `sim_calls` log, call back / message, marked seen on
      open) and Opt-outs (everyone reads it; the owner adds and removes, `managePhoneOptOuts`).
      A thread (`thread_screen.dart`) is marked read when opened, shows delivery state per
      message, STOP / START notes, and a reply box; a number that is not a Nepali mobile says
      it cannot be answered. The menu badge is unread texts plus unseen calls
      (`phoneBadge`), read at launch and kept current by the shared badge refresh
      (see the wiring task below); the screen polls every 45 s only while Phone
      is on screen, the app is in the foreground and nothing is pushed over it, and is not
      built until Phone has been opened once (the shell mounts every destination at launch).
      Send copy is the console's: "Enter a Nepali mobile number (98XXXXXXXX)", "Write a
      message first", "A message is at most 1000 characters". Call forwarding, delivery
      reports and the SIM settings stay on the web console. PLANNING.md §5 lists the RPCs.
      No version bump (single 2.0.0 release at the end).
- [x] **3.1 Card stock on the phone (printed numbers).** A **Cards** destination (desk and
      up; Front desk group, menu-only, `StaffCapability.manageCards`) with two tabs: **Stock**
      (every printed card by the number on it, "NO. 0004", with its chip or "Not linked", status
      and holder; search by number, holder, member code or chip UID; filters mirror the console)
      and **In use** (every member who holds a card, printed, older-with-no-number, or none; a
      member without a printed card can be given one). Per card: *Link chip* (a recent unknown
      tap, or a typed UID), *Assign to member* (member search, then a chip if it has none, then
      "Replace their existing card" if they hold one), *Mark lost / retired* (a reason is
      required), *Mark found*; a card in someone's hand offers only "Open member" -- the RPCs
      refuse the rest and the menu does not dangle it. Owner and manager (`numberCards`) see
      "Print new cards from the web console. The next free number is N." -- numbering a run and
      the designer end in a print-shop PDF and stay on the console. The member's card sheet now
      starts from the printed number ("Leave blank for a card with no printed number"), and the
      Actions tab shows `NO. 0004` before the chip UID. Member search also matches a card
      number (`card_no.eq.N` when the term is numeric, as `members.ts` does). Repository
      `lib/data/cards/` mirrors `lib/db/card-stock.ts`; `CardStockStatus` (free/lost/retired)
      fails loudly on an unknown value. Every refusal (23001 "in someone's hand", "no chip
      linked yet", "That chip is card 0007", 42501) is shown inside the sheet in the database's
      words, and nothing behind it is re-read until a write succeeds. The lists re-read after
      every card change (the member screens' assign and revoke too, through
      `refreshCardLists`), on return from a member opened from here, when Cards becomes the
      active destination and on pull-to-refresh; no polling.
      Decisions: no summary count tiles (YAGNI); the assign sheet reads the member's live card
      (not just the printed number) to decide "they hold one", so an older chip with no number
      is not mistaken for an empty hand -- the console reads the number alone and refuses after
      the press; the member card sheet is select-then-confirm (as the console) instead of the
      old tap-to-assign-immediately. Pre-existing, not fixed here: the unknown-tap list is not
      filtered of chips already live on a member (the RPCs clear them on success).

- [x] **4.4 App invites + who is on the app.** A member's Actions tab has the
      console's "Mobile app" row (Not invited yet / Invited <date> by SMS|email /
      Signed in to the app <date>; "Invite to the app" → "Send new invite") and
      "App activity" (each invite and its outcome, sign-ins, and an
      `app_invited_at` newer than the newest visible invite read as "Sending...",
      since a queued invite is hidden from staff). The invite sheet picks
      page / iPhone / Android / custom, SMS or email, shows the database's own
      preview (PIN masked) with its `problem`, `can_sms` / `can_email` and
      per-channel problems, warns "Sending makes a new PIN. Their old PIN stops
      working.", and enables Send only for a preview rendered for what is on screen.
      Custom text is checked client-side (`appInvitePinOk`, ≤ 480) and by the
      RPC. The members list carries "On app" / "Invited" chips, a "Member app
      (active members)" adoption line, and, for owner and manager, "Invite to
      app" in an overflow beside the search box (bulk head-count: eligible /
      no mobile or email / invited in the last 7 days / on the app; result
      `{sent, skipped, failed, first_error}` summarised). The `{{pin}}` rule is
      also enforced in the template editor for the three invite wordings (hint,
      red state, Save withheld, controller refusal; deferred from 0.1). New
      capabilities `inviteToApp` (front desk and up) and `bulkInviteToApp`
      (owner, manager). `Member` gained the four `app_*` columns and
      `NotificationMessage` the SIM `delivery_status` / `delivered_at`. Two
      deliberate differences from the console: no QR of the download link (the
      stack has no QR package, so the link is shown as selectable text; a copy
      or share button on it would close most of the gap), and a bulk failure
      toast carries `first_error`. The old email-link invitation tile is gone,
      and so is its code (`MembersRepository.inviteMemberToApp`,
      `MemberAdmin.inviteToApp`, the `invite_member` RPC call). The list's
      chips and adoption line are re-read on pull-to-refresh and whenever
      Members becomes the active destination again (Fix round 1). The profile's
      "App invite pending" notice now reads the `app_*` columns (the new RPC
      never writes the legacy `invited_at`).
- [x] **Task 2.5 — Notification log upgrades for SIM SMS.** `NotificationMessage`
      gains `route`, `deviceId`, `simAttempts`, `deliveryStatus`, `deliveredAt`
      (all nullable or defaulted, so an older row still decodes); each log row gets
      a "Via" line ("Via SIM" with the reader's name and "N SIM tries", or "Via
      <gateway>") and delivery ticks for a SIM message with a report (one tick:
      sent, two: delivered, a cross: "Not delivered"). A PIN text
      (`pin_reset`, `app_invite*`) is never offered "Send again" -- the row menu
      says "A PIN text cannot be sent again. Send the member a new PIN instead."
      and offers "Send new PIN" / "Send new invite" only once a host passes
      `NotificationLogScreen.onSendNewPin` (wired by the wiring task below). Owner-only read-only route banner
      (`SmsRouteBanner`, from `sms_route` + `org_can_send`) above the log; reusable
      on the announcements tab, which is not wired here. Also fixes
      `NotificationRule.isImmediate`, which left out `membership_renewed` (the
      console lists five). Not done: the console's "Via" filter.
- [x] **Task 4.1 — Renewal requests.** A "Requests" destination (Front desk group,
      side menu only, desk and up via `handleMemberRequests`) lists pending
      `renewal_requests` with the member's `member_overview` slice, as the console's
      `/members/requests`: "Typed on the page: …", "asked N×", plan and expiry, Renew,
      Mark done, Reject with "Note (optional)" (`handle_renewal_request`). The badge
      counts pending requests in the branch scope; a failed count is no badge. The
      list is re-read on open, on pull-to-refresh and every 45 s while the
      destination is on screen and the app is in the foreground. A refusal keeps
      the database's own sentence (`rpcFailure`) and leaves the row in place. The
      member profile's Actions tab shows a pending ask as a banner and past asks
      folded, as `member-renewal-requests.tsx`.
- [x] **Task 4.2 — Member PIN controls.** A "Member app PIN" row on the member
      profile's Actions tab (desk and up, `managePins`; a trainer sees nothing) opens
      one sheet with the console's `member-pin-controls.tsx` flows: status ("No PIN" /
      "PIN set <date>" / "Locked until …"), Generate new PIN (shown once with Copy PIN;
      the sheet cannot be dismissed by the barrier, back or a drag while it shows), Send new
      PIN by SMS (off with the console's hint when the record has no phone), Set
      custom PIN (exactly 6 digits), Remove PIN. The generated PIN lives only in an
      auto-disposing provider the sheet watches: gone when the sheet closes or the app
      goes to the background, and the state's `toString` is redacted.
- [x] **Task 4.3 — Forgot-PIN requests.** The Requests destination now has two tabs,
      Renewals and PIN resets (counts on the tabs). The PIN resets tab lists pending
      `pin_reset_requests` with the member's card and phone, as the console's "App PIN
      resets": Send new PIN by SMS (off with "No phone on the record"; the dialog stays
      open on the RPC's refusal, e.g. "This member has no mobile number to text…" /
      "SMS is not set up for this gym…"), Hand over at desk (the Task 4.2 PIN sheet),
      Dismiss (`handle_pin_reset_request`). The badge is renewals + PIN resets, each
      count failing to 0 on its own. A new PIN from the profile sheet refreshes the
      list and badge (it closes the request in the database).
- [x] **Discovered (Task 4.3):** wire the Task 2.5 delivery-log "Send new PIN" row action
      and merge `pin_messages_waiting` into the log (done by the wiring task below).
- [x] **Tasks 4.1–4.3 fix round 1.** The PIN sheet is not draggable (a drag popped the
      reveal past `PopScope`) and cannot be dismissed while an action is in flight; a
      generate response without a PIN is a failure. Badge counts refresh through one
      mechanism (`staff_badge_refresh.dart`): when the side menu opens, on resume, and
      every 2 minutes while the app is in the foreground and signed in; the Visitors
      destination now carries `newAppBookingsCountProvider` as its badge. The console's
      "Auto-send is on…" sentence is on the PIN resets tab (`getPinResetAutoSms`).
      `rpcFailure` moved to `features/common`.

- [x] **5.1 Gym schedule.** Settings -> Gym schedule (owner and manager,
      `StaffCapability.manageGymSchedule`): weekly days off through
      `set_org_setting('weekly_off', [..])` and one-off holidays through
      `add_org_holiday` / `remove_org_holiday`, in the console's sentences
      (`OrgScheduleRepository`, `ScheduleScreen`, `holiday_form.dart`). The
      attendance calendar that reads them is the LOG Fitness app's.

- [x] **5.2 Send now.** "Send now" beside "Save wording" in the wording editor of
      Settings -> Notifications, one per message, for the renewal reminder,
      dues reminder, birthday greeting and visitor follow-up (owner only, the
      card's own gate), as the console places it: a sheet that counts who
      would be texted and who is left out (reminded in the last 3 days, no
      usable number), shows one message as it will read, can try it on one
      number first, and then queues it (`previewSendNow` /
      `sendNotificationNow`, `SendNowSheet`, `SendNowController`). It sends
      the saved wording; a wording box with unsaved changes is named in the
      sheet. The 2.0 brief put the button on the rule rows; that was
      reversed in fix round 1 (console parity).
- [x] **Top bar "+" and one Check-in destination** (owner, 2026-12-10): the floating Register and
      Log walk-in buttons became a "+" in the top bar; "Who came" became Check-in's History tab.
- [x] **Task 2.3 — Collection date range, check-in history, last visit, attendance paging.**
      `PaymentsRepository.dailyCollection({on, to, branchIds})` sends `p_on` / `p_to` as wire
      dates and omits whichever is null (`dailyCollectionParams`). The Collection sheet has From
      / To pickers and Today / Last 7 days / Last 30 days chips (`DayRangeBar`,
      `CollectionRange`); the chips are measured against the org's today
      (`todayInOrgTimezone()`), "Today" stays the open default so the database decides the day,
      and the provider is auto-disposed so a returned-to "Today" is re-read, not replayed. New
      check-in history (now the History tab of Check-in; it was a destination of its own): the
      console's `/check-in/history` -- day or range, true total, keyset-paged on
      `attendance_detail` (`listAttendance` + `AttendanceCursor`, shared `attendanceLogProvider`).
      Its Out time, like the Attendance tab's, shows only when `track_check_out` is on (Task 2.2);
      a check-out re-reads this paged log.
      A member's Attendance tab uses the same paged log and says how many visits there really
      are (it used to stop at 60). `MemberOverview.lastVisitOn` shows as "Last visit ..." on the
      member list and profile. Not done, on purpose: the sheet totals are still derived from
      `daily_collection` rows, so `daily_collection_summary.on_date` (the window's first day,
      not a per-day breakdown) is unused. Pre-existing and left: `memberAttendanceProvider` /
      `listForMember` are now unused by any screen. Console's `/check-in/history` takes any staff
      role; here it follows Check-in (front desk and up) because a trainer's shell is classes only.

- [x] **Wiring between the merged 2.0 tasks.** The delivery log's "Send new PIN" opens
      the member's PIN sheet and "Send new invite" opens the invite sheet on the failed
      row's link and channel (`MessagesScreen`). Queued app invites and Forgot PIN texts
      (`pin_messages_waiting`, PIN masked) are merged into the log by time and into the
      Waiting count, under the log's filters; if that read fails the log shows the table
      rows only. Pull-to-refresh now re-reads the counts too. The Phone unread badge uses
      the shared `StaffBadgeRefresher` (menu open, resume, 2-minute poll) and the inbox's
      own off-screen refresh is gone. Three never-used constants deleted.
- [ ] **Discovered (wiring task):** `staff_shell_test.dart` "the Phone dot and badge follow
      the count" still expects the old refresh path (a re-read on changing screen, no
      timer) and needs rewriting in the testing pass.
- [ ] **Discovered (wiring task):** `member_lookup_panel.dart` / `member_lookup_controller.dart`
      (and the controller's test) have no caller; they were already orphaned on `main`.
- [ ] **Discovered (wiring task):** remove `memberAttendanceProvider` and
      `AttendanceRepository.listForMember`: Task 2.3 is merged and nothing calls them.

- [x] **6.3 Docs.** PLANNING.md, CLAUDE.md, this file and `docs/STORE_LISTING.md`
      ("What's new in 2.0") brought level with the code. No CHANGELOG in this repo.
- [x] **7.1 (part) Version 2.0.0+16** (highest build in App Store Connect was 15).
- [ ] **7.1 (rest)** Full gates, IPA and signed AAB builds; upload only with the owner's OK.
      This build must be on every staff device before the fees cutover in
      `logfitness_saas/TASKS.md`.
- [x] **Owner (2026-12-10):** the Check-in screen lists today's check-ins (door taps
      included) while the search box is empty (`today_check_ins.dart`).

## 2.0 owner decisions (2026-12-10)

- [x] Walk-in, register and edit member forms refuse short phone numbers
      (`domain/validation/phone_number.dart`: 7 digits; a Nepali mobile all 10).
      Stricter than the console, which accepts 5 characters.
- [x] A saved walk-in is reported saved even when the list re-read fails.
- [x] Walk-in form refuses a number already in the log, as the console's
      `findVisitorByPhone` does (org-wide, every status; typed spelling and the same
      without spaces / hyphens). On an edit only a changed number is checked, against
      other rows. A failed lookup saves nothing. No link to the other visitor: the
      console offers none. No database constraint, so two desks can still race.
- [x] Classes hidden. A trainer gets Visitors and check-in History; a role with
      no screens gets `staff_no_screens_screen.dart`.
- [x] Front desk freeze / unfreeze / cancel / refund follow the role's keys; hidden
      while the keys are unknown, and on rows at another branch.
- [x] Account -> Staff opens on Staff; Roles is the second tab.
- [x] `flutter analyze` clean. Tests updated but not run.

Backend findings for `logfitness_saas` (not fixed here):

- [ ] `freeze_membership`, `unfreeze_membership`, `cancel_membership` and
      `set_member_left` return success with nulls (nothing changed) when RLS
      filters the update, e.g. another branch's row. `reactivate_member` raises.
- [ ] `set_member_left` / `reactivate_member` have no `has_permission('members.edit')`
      guard, so unticking that key does not stop the RPC.
- [ ] `reverse_payment` and the two `adjust_membership_*` use `if not (jwt_is_owner()
      or ...)`, which does not raise when `staff_role` is NULL; only the earlier
      staff-id and permission checks cover it.
- [ ] The money write policies accept any one money key for a direct table write.
- [ ] The console shows Freeze / Cancel on another branch's membership.

## 2.0 testing phase (not started)

Owner instruction, 2026-12-10: implement first, test later. From that point the only
gate was `build_runner` + `flutter analyze` (clean).

### Tests and lint

- [ ] Run the full suite on the final tree. It has never run there. The last full runs
      were on earlier trees or task branches (1196 passed at the 6.2 merge, 1298 on the
      4.4 branch); a run on `feat/v2` was stopped before it finished.
- [ ] Run `dart run custom_lint` on the final tree.
- [ ] Expected to fail: `staff_shell_test.dart` "the Phone dot and badge follow the
      count" (expects the removed refresh path).
- [ ] Expected to fail: `staff_shell_test.dart` menu-order assertion (Staff vs Phone).
- [ ] Likely to fail: `staff_capabilities_test.dart` exact sets per role (Task 3.5 added
      capabilities).
- [ ] Write tests for 3.5 (permission narrowing, `StaffPermissions` re-reads, each gate
      site), 3.6 (Users & Roles tab and editor) and the wiring (row actions, waiting PIN
      texts, Phone badge refresh). None exist.

### Reviews not done

- [ ] Tasks 3.5, 3.6 and the wiring task: no review.
- [ ] The last merges into `feat/v2` (3.1, 2.3 with its conflicts against 2.2, wiring,
      3.5/3.6): not reviewed.
- [ ] Review fix rounds never re-reviewed: 2.2, 3.1, 4.1-4.3, 5.1-5.2, 5.3.
- [ ] Final whole-branch review.

### Never checked on a device or the live database

- [ ] No 2.0 screen has been run on a device or emulator (widget tests only).
- [ ] Check in / check out and "In the gym now" against real data; a stale cross-branch row.
- [ ] Check-in History paging with more than 50 check-ins.
- [ ] Top bar "+" (Register member / Log walk-in) and the Check-in Today / History tabs on a real phone, including 320 pt.
- [ ] Door cards: link, assign, lost/retired, staff cards, with a real reader.
- [ ] App invites (single and bulk), member PINs, renewal and PIN-reset requests; queued
      PIN texts showing as Waiting with the PIN masked.
- [ ] Send now, weekly days off and holidays, holiday date picker.
- [ ] Gym phone: receive, reply, calls, opt-outs.
- [ ] Staff invite and password reset from the app. First confirm the live
      `staff-password-reset` version includes the `staff.edit` check.
- [ ] Per-gym permissions: narrow a role on the console, resume the app, screens go;
      a manager on a custom role without `staff.edit`; Users & Roles save and delete.
- [ ] `/link` for a new, ambiguous (P0003) and inactive staff login.
- [ ] Whether `authenticated` may call `org_can_send` (by the migrations it may not; the
      route banner then falls back).

### Owner questions to raise

- [x] Front desk refund, freeze and cancel: follow the role's keys.
- [x] Account -> Staff: opens on Staff.
- [x] Classes: hidden for 2.0.
- [x] Archive / restore a member follows `members.edit`, front desk included, at the
      member's home branch only; mark-as-left / reactivate likewise stay hidden
      while a desk's keys are unknown.
- [ ] The bottom bar is hidden on menu-only screens. Keep?

### Deferred minor findings

From the task reviews and reports; not all re-checked against the final tree.

- [ ] App-wide: Riverpod's default retry shows a spinner for about 38 s before a first-load failure.
- [ ] App-wide: `mapError` replaces some RPC 42501 sentences (Adjust price among them) with the generic refusal.
- [ ] Auth: a claims decode error on `/link` becomes a retry loop; stale doc comments in `link_screen.dart` and `auth_deep_links.dart`.
- [ ] Fees: unknown `charge_rule` fails the whole read; plan screens use `FeeSetup.legacy` for display; "Add fee" / "Edit fee" differ from the console.
- [ ] Menu: the count dot has no semantics label; the shell rebuilds on every count change.
- [ ] Freeze: a null `freezeAvailable` reads "Used".
- [ ] Visitors: the 45 s poll keeps running while the tab is hidden; `reloadQuietly` can race a manual refresh; hints delay first paint.
- [ ] Check-out: setting and roster are not re-read after a change made elsewhere; "They were already checked out." is practically unreachable; the roster strictly decodes fields it never shows.
- [ ] Check-in History: tiles vanish on an empty day; duplicated snackbar listener; `loadMore` during refresh unchecked.
- [ ] Delivery log: no "Via" filter; the Via line can ellipsize early; no SIM reader name on the member's Messages tab; `getSmsSendingStatus` untested.
- [ ] Cards: invalid-UID wording differs from the console; no summary tiles; no card number on member rows; unknown-tap list includes chips already in use; a late page can land after a write.
- [ ] Staff: a failed roles read leaves an empty picker with no reason; unknown `staff.status` fails the list; the invite lists every branch to a manager; detail screen needs splitting.
- [ ] Requests: the copied PIN stays on the clipboard; the two request repositories duplicate logic; small tap targets on member names.
- [ ] App invites: chips flicker on load more; preview retries swallow network errors; no QR of the download link; "Sending..." can go stale past 25 messages; sheet may be dragged shut mid-send; legacy-only invite shows "pending" beside "Not invited yet".
- [ ] Gym schedule and Send now: one busy flag labels both buttons; a test refusal is reworded as owner-only.
- [ ] Phone: SMS segment count differs from the console; call log re-read grows with paging; `*` and `#` stripped when dialling; Remove buttons vanish while busy.
- [ ] Adjust price: no test of the Actions-tab wiring; typed values are lost on a failed write; one test comment misstates the console.
- [ ] Large files to split: `app_invite_sheet.dart`, `membership_action_panel.dart`, `staff_detail_screen.dart`.

### Outside this repo

- [ ] `logfitness_saas/TASKS.md`: tick the Flutter items for the new notification events,
      Adjust price and hiding check-out; correct the line saying Gym Tross keeps a member shell.
- [ ] `logfitness_membership_flutter/TASKS.md`: tick and reword "Gym Tross cleanup".
- [ ] Confirm `/forgot-password` is in the Auth redirect allow-list (staff reset emails).

## Settings -> Devices (2026-12-11)

- [x] Devices screen matching the console's `/settings/devices`: register, rename,
      rotate key, disable/enable, SIM modem (owner), Open phone. New capabilities
      `manageDevices` and `manageSimModem`; the key is shown once and kept nowhere.
- [x] Settings Messaging row reads `smsSendingStatusProvider`, so a SIM gym is no
      longer "Not set up".
- [x] Owner feedback "lots of options and scrolling": one-line row subtitles and
      tighter sections; compact reader cards with an overflow menu.
- [ ] Try on a phone against the live project (register, rotate and SIM toggle
      change what the real door accepts: agree a test reader first).

## Member chat from Requests and member rows (owner, 2026-12-11)

- [x] "Message" on renewal and PIN reset cards, and "Chat" in the member SMS
      sheet, open the Phone thread (owner/manager, SIM route); one-way otherwise.
- [ ] Try on a phone against the live SIM (sends a real SMS).
- [ ] `phone_send` does not check `members.notifications_opt_out`; decide in
      `logfitness_saas` whether it should.

## Update available (2026-12-11)

- [x] iOS: iTunes Lookup check, dialog at most once a day per version, version row at
      the bottom of Settings (`features/app_update`). Android: nothing; there is no
      public listing to ask. Add a check there if the app is published.
- [ ] Check on a real iPhone with a build older than the App Store's.

## 2.1: Users & Roles like the console (2026-12-18)

- [x] Custom roles are any mix of permissions; the access level is worked out from the
      ticks (`roleLevelFor`); no base role picker; "Add all from" and "Clear all". People
      edit only roles below their own (`manageableLevels`): managers now get Users & Roles
      for front desk and trainer level roles.
- [x] Add staff: "Activate now" (default on) sets the password through
      `staff-password-reset`; unticked adds them as Invited. Invited listed first with
      Copy invite on their record.
- [x] Staff trash: Move to trash, Trash screen with Restore, owner-only Delete forever
      (saas `20261218100000_staff_trash`, `20261218110000_staff_trash_reach`).
- [ ] Check on a device signed in as owner and as manager.

## Register form: photo, plan on by default, discount reason (2026-12-18)

- [x] Register a member: round "Add photo" button in Who (Take photo / Choose from
      gallery). Held until `register_member` returns, then uploaded through
      `MemberAdmin.setPhoto` (same `member-photos` bucket and `<org>/<member>/<ts>.<ext>`
      path as the console). A failed upload keeps the member and shows a Retry snackbar
      that still works after the form closes. This reverses the 2026-09-11 "registration
      takes no photo": the upload-after-register order is what keeps the member safe.
- [x] "Sell a plan now" is on by default; turning it off still registers only.
- [x] `DiscountReason.requested` ("Asked for a discount"), before `other`, to match the
      console's new `public.discount_reason` value.
- [x] Visitor form: the `public.visitors` trigger's `23505` / hint `visitor_is_member`
      shows its own sentence with Open (member profile); the form keeps what was typed.
- [ ] Check photo capture on a real iPhone and Android phone (camera + gallery,
      permission denied path, failed upload Retry).
- [x] Profession and Blood group (saas `20261218150100_split_payment_methods.sql`:
      `members.profession` 1-80 trimmed, `members.blood_group` one of the eight, plain
      text with check constraints; `register_member` takes `p_profession`,
      `p_blood_group`). Register form "About them" (after Gender, before Notes), the
      edit form, and a line under the profile header. Sent only when set.
- [x] Review fixes: back is held while the post-registration photo uploads (PopScope),
      and `setPhoto` gives up after 30 s (`kPhotoUploadTimeout`) as a retryable
      failure; the sale switch says why the button is off beside it (fees not read,
      plans not read, no plans) and starts off at a branch that sells no plans; the
      visitor form's Open holds its NavigatorState; a failed `readAsBytes` is a
      snackbar; the photo type is sniffed from the bytes, so a HEIC is refused
      instead of uploaded as `image/jpeg` (profile photo field too).
- [ ] 2.2.0+18 (App Store 2.1 is build 17): build, upload, and check the register
      form on a device (photo + timeout, Profession / Blood group, sale off at a
      plan-less branch).

## Open questions

- [ ] Nepali-language UI at launch, or English-only? (the member shell it bit hardest on is gone; members use the LOG Fitness app)
- [ ] Is the home branch binding for billing, or can any branch collect a renewal?
- [x] How much staff parity belongs on mobile — is Phase 6 worth building, or does the console stay sole surface?
      Answered 2026-09-09: **full parity**, both surfaces. See "Staff parity
      programme" above. The console is not retired; the two ship the same
      capabilities and the database stays the single boundary for both.
- [ ] Push provider — FCM directly, or OneSignal? Affects the upstream fanout contract
- [ ] Do trainers get PT-session tooling? (v1: Visitors and check-in history)
- [x] Phone OTP member login — moot here since 2026-12-10: member login belongs to the LOG Fitness app
