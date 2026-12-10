# PLANNING — Lord of Gyms Mobile

Read this at the start of every session. It is the architectural contract.
Product context: `../logfitness_saas/docs/PRD.md`. Backend contract: `../logfitness_saas/PLANNING.md`. Work queue: `TASKS.md`.

---

## 1. What this is

One Flutter binary, one staff shell, one Supabase project — the same Postgres that backs the
staff web console at `logfitness_saas`. There is no separate backend and no bespoke API: the
app speaks `supabase_flutter` to the same tables under the same RLS policies.

**Gym Tross is staff-only (owner decision, 2026-12-10).** Owner, manager, front desk and
trainer. **Members use the separate LOG Fitness app** (`../logfitness_membership_flutter`);
the member shell that used to live here (plan status, payments, QR pass, class booking,
messages) was removed in Task 6.1 of the 2.0 parity plan. A signed-in non-staff account is
signed out with "Gym Tross is for gym staff. Members, use the LOG Fitness app." Member
*management* — the list, detail, lifecycle, payments, messages, app invitations — is staff
work and stays.

**Staff** authenticate with email and password using the same accounts as the web console.
Mobile owns the counter: scan check-in, collect payment, walk-in signup, renewals, today's
collection — and, since the parity decision of 2026-09-09, the rest of the member surface too:
the visitor log, the member list and detail, the membership lifecycle, refunds and reversals,
archiving, and member-app invitations. **Staff administration came here on 2026-12-10**
(owner decision) — inviting staff, status, roles and branch assignments, staff door cards and
clock-ins, and password resets. **What stays on the web console is creating branches** —
along with timetable editing and plan catalog management. **Notification gateway
configuration moved here on 2026-09-12** — see `TASKS.md`, "Notifications parity" — so the
whole messaging surface now lives on both clients: the delivery log, the gateway, the
reminder schedule, the gym's own wording, and sending one member or one walk-in a message
by hand. See `TASKS.md`, "Staff parity programme".

---

## 2. Stack

| Layer | Choice | Notes |
| --- | --- | --- |
| SDK | Flutter 3.38 / Dart 3.10 | Pin the constraint in `pubspec.yaml`. Installed globally; no fvm, no melos. |
| Backend | `supabase_flutter` | Auth, PostgREST, Realtime. Same project as the web console. No separate backend. |
| State + DI | `flutter_riverpod` + `riverpod_annotation` | Codegen providers. No global singletons, no service locator. |
| Routing | `go_router` | Typed routes with a single auth + role redirect guard. |
| Models | `freezed` + `json_serializable` | Generated off the Supabase schema. Never hand-written. |
| Codegen | `build_runner` | Shared by riverpod, freezed, and go_router. |
| QR | `mobile_scanner` | Staff scans; member screen renders the minted token. |
| Photos | `image_picker` | Camera or gallery, for the member photo. Added 2026-09-11. Downscaled and re-encoded on pick, because the `member-photos` bucket caps an object at 5&nbsp;MB and a phone camera clears that on its own. Not `camera`: this needs one still image with the system UI, not a viewfinder. |
| Push | `firebase_messaging` | Declared, and still with zero references behind it. FCM vs. OneSignal is still open — see §10 — and push was **explicitly deferred** when the rest of the notification surface landed on 2026-09-12. |
| Session | `flutter_secure_storage` | Refresh token at rest. |
| Preferences | `shared_preferences` | Non-secret settings that survive a restart — the theme choice today. Deliberately not `flutter_secure_storage`: a display preference is not a credential, and putting it in the keychain would blur where secrets live. |
| Formatting | `intl` | Money and dates. Locale and timezone come from `orgs`, not from the device. |
| Lints | `flutter_lints` + `custom_lint` + `riverpod_lint` | `flutter analyze` clean is a merge gate. |

Anything not in this table is undecided. Add it here before adding it to `pubspec.yaml`.

---

## 3. Architecture rules — non-negotiable

**Backend ownership.** The schema belongs to `logfitness_saas`. This repo contains no
`supabase/migrations/`, no SQL, and no seed data. A missing column is a task in the other
repo's backlog, not a workaround here.

**RLS is the boundary.** Every read is scoped by policy against the JWT claims
`{org_id, role, branch_ids[]}` set by the Supabase access-token hook. Client-side filtering is
for presentation only. A query that would leak across tenants if the filter were removed is a
policy bug and must be reported upstream, not patched in Dart.

**Money.** Integer paisa in `int`, end to end. Convert to a decimal exactly once, in the
formatter at the render boundary. Never in a query, a sum, a comparison, or a controller.
Currency comes from `orgs.currency` (default `NPR`), never hardcoded at a call site.

**Derived status.** `members.status` is recomputed by a database trigger. The app reads it and
never writes it. The same holds for anything else the database derives.

**Transactions via RPC.** A user action that touches more than one table calls the existing
Postgres RPC. Renewal is `renew_membership`, not an insert into `memberships` followed by an
insert into `invoices`. If an action has no RPC, the RPC is the first task, upstream.

**Append-only history.** Renewals insert. Refunds are negative `payments` rows carrying a
reason. The app exposes no path that deletes or edits a financial row.

**Generated types.** Model classes are produced from the schema and regenerated whenever a
migration lands upstream. Dart enums mirror the Postgres enums value-for-value; an unknown
value must fail loudly rather than silently fall through to a default. **One exception
(owner-approved 2026-12-10): `NotificationEvent` and `NotificationProviderKind`** — see §5.

**Role shell.** `go_router`'s redirect reads the resolved principal and routes staff to the
staff shell; there is no member shell (members are signed out, see §1). This is navigation, not
authorization — the database decides what the session can actually see.

**Offline stance.** Deferred, not solved. Cache reads aggressively and keep the check-in
interaction optimistic so the counter never blocks on the network. Do not build a local write
queue, a sync engine, or a local database in v1.

---

## 4. Roles

| Role | Surface | Capabilities |
| --- | --- | --- |
| `front_desk` | Staff shell | Check-in (scan and manual), collect payment, walk-in signup, renewals, today's collection. Scoped to assigned branches. |
| `trainer` | Staff shell | Own classes and sessions, attendance for them. Scoped to assigned branches. |
| `manager` | Staff shell | Everything front desk can do, plus member management, freezes, cancellations, refunds, and branch reports. Scoped to assigned branches. |
| `owner` | Staff shell | Manager capability across every branch in the org. Creating branches stays on the web console. Staff administration — inviting staff, status, roles and branch assignments — is in this app since 2026-12-10 (`manageStaff`, owner and manager; RLS bounds a manager to front desk and trainers at their own branches). Notification configuration — the gateway, the reminder rules and the templates — is owner-only here too, and the RLS policies on `notification_providers`, `notification_rules` and `notification_templates` say so independently of any gate in `staff_capabilities.dart`. Everything else reached parity on 2026-09-09; see `TASKS.md`, "Staff parity programme". |

Staff roles match the `staff_role` Postgres enum exactly. `member` is a distinct principal type
that reaches the database through its own RLS policies — from the LOG Fitness app, not this
one. A session carrying a `member_id` claim is signed out here.

---

## 5. Data model

The schema is defined and owned upstream. **Source of truth: `../logfitness_saas/PLANNING.md` §5
and `../logfitness_saas/supabase/migrations/`.** Do not restate or fork it here. What the client
must know:

**Identity.** `members.phone` is unique per org — phone is the identity anchor in this market,
and stays the search key. Login is by invited email; phone OTP is deferred. `members.auth_user_id` is nullable and is the link this
app populates. `members.home_branch_id` sets the member's home branch.

**Postgres enums the client mirrors:**

```
member_status      active | expired | frozen | left
membership_status  upcoming | active | frozen | expired | cancelled
plan_type          time | session_pack
payment_method     cash | esewa | khalti | fonepay | bank | card
payment_kind       payment | refund | reversal
invoice_status     unpaid | partial | paid | void
staff_role         owner | manager | front_desk | trainer
member_gender      male | female | other

notification_channel   sms | viber | email
notification_event     renewal_reminder | dues_reminder | birthday_greeting |
                       staff_invite | test_message | custom_message |
                       visitor_welcome | visitor_follow_up | announcement |
                       member_welcome | payment_received | dues_cleared |
                       membership_renewed | pin_reset | app_invite |
                       app_invite_ios | app_invite_android
notification_provider  sparrow_sms | aakash_sms | smspasal_sms |
                       viber_business | resend_email | custom_http | log_only |
                       device_sim
notification_status    queued | sending | sent | failed | cancelled | skipped
announcement_audience  members | visitors | both
announcement_status    scheduled | sending | cancelled
```

`announcement_overview.state` (`cancelled | scheduled | sending | sent`) looks
like one of these and is not: it is a `case` expression in the view, derived
from the outbox. It is mirrored as `AnnouncementState` in
`lib/data/announcements/announcement_overview.dart` rather than in
`postgres_enums.dart`, with the same throwing `fromDb`.

`notification_provider` is mirrored in Dart as `NotificationProviderKind`: the
Postgres enum and the `notification_providers` table share a name and Dart
cannot. `fromDb` throws on an unknown value **by design** for `notification_channel`
and `notification_status`, so adding a value to either upstream needs a client
release before anything can emit it. `notification_event` and `notification_provider`
are the one exception, below: they decode an unknown value to `unknown` instead of
throwing, so a new value there needs a client release only before the app can *name*
it, not before the delivery log can show it.

**The exception to "fail loudly" (owner-approved 2026-12-10).** `NotificationEvent`
and `NotificationProviderKind` — and only those two — carry an `unknown` member
and decode anything they do not recognise to it (`@JsonKey(unknownEnumValue: …)`
on every model field, `fromDb` returns it). The delivery log is read to find out
what happened, and it must not die because the server learned a new kind of
message: production wrote `pin_reset`, `app_invite*` and `device_sim` rows before
any build knew them, and the strict decoder turned each into "Something went
wrong" for the whole log. The log row reads **"Other"**. `unknown` is read-only:
`toDb()` throws `StateError` (it is never sent to the server), and every picker,
filter and template list uses `NotificationEvent.selectable`, which leaves it
out. A *rule* for an unknown event is not hidden: as in the console, it is listed
under an "Other" heading with its own toggle. Every other enum keeps failing
loudly. Adding a real value is still the
right response; `unknown` only stops the log dying in the meantime.

**RPC surface — call these, do not reimplement:**

```
register_member       renew_membership     record_payment
refund_payment        reverse_payment      adjust_membership_dates
freeze_membership     unfreeze_membership  cancel_membership
set_member_left       reactivate_member    archive_member
restore_member        invite_member        convert_visitor
check_in_member       check_out_member     in_gym_now
mint_qr_token         verify_qr_token      current_staff
daily_collection(...) arrears_report(p_branch_id default null)

enqueue_notification                 retry_notification
cancel_notification                  member_notification_preview
send_member_notification             visitor_notification_preview
send_visitor_notification            notification_template_preview
org_notification_locale              notification_has_credential
set_notification_credential          clear_notification_credential
request_notification_gateway_balance read_notification_gateway_balance
sms_route(p_org_id)                  org_can_send(p_org_id, p_channel)
pin_messages_waiting(p_branch_ids default null)

announcement_audience_count          send_announcement
send_announcement_test               cancel_announcement

assign_member_card(p_member_id, p_card_uid, p_replace default false)
revoke_member_card(p_member_id, p_reason)

next_free_card_no()
link_card_stock_uid(p_card_no, p_card_uid)
assign_card_stock_to_member(p_member_id, p_card_no, p_card_uid default null,
                            p_replace default false)
set_card_stock_status(p_card_no, p_status, p_reason default null)

adjust_membership_discount(p_membership_id, p_discount_paisa, p_discount_reason,
                           p_reason, p_discount_note default null)
app_invite_preview(p_member_id, p_format, p_custom_body default null,
                   p_channel default 'sms')
invite_member_to_app(p_member_id, p_channel default 'sms',
                     p_format default 'page', p_custom_body default null)
app_invite_bulk_count(p_audience, p_channel default 'sms')
invite_members_to_app_bulk(p_audience, p_channel default 'sms',
                           p_format default 'page', p_custom_body default null)
handle_renewal_request(p_request_id, p_status, p_note default null)
member_pin_status(p_member_id)       clear_member_pin(p_member_id)
set_member_pin(p_member_id, p_pin default null)
send_member_pin_sms(p_member_id)     handle_pin_reset_request(p_request_id)
```

The four app-invite RPCs (`20261210050100`–`20261210050800`, 2.0 parity Task 4.4)
are what "Mobile app" on a member's Actions tab and "Invite to app" on the list
call. `invite_member_to_app` makes a **new PIN** and queues the invite; only a
masked destination comes back, never the PIN, which is scrubbed from every copy
staff can read. `app_invite_preview` / `invite_member_to_app` guard on
`member_pin_authorize` (`jwt_can_serve_members()`, plus the member's branch
outside the owner) and the two bulk RPCs on owner / manager; they raise their
sentence for the desk under 23514, P0002 and 42501, which the app shows as
written. `invite_member` (the old email link) is no longer called from any
screen, and its Dart wrapper is gone.
phone_conversations(p_search default null, p_limit default 50)
phone_thread(p_msisdn, p_limit default 100)    phone_send(p_to, p_body)
phone_mark_read(p_msisdn)                      phone_mark_calls_seen()
phone_unread_counts()                          phone_set_opt_out(p_msisdn, p_out)
```

The seven Phone RPCs are the gym SIM's inbox (2026-12-06 onward, 2.0 parity
Task 5.3). Reading and replying (`phone_conversations`, `phone_thread`,
`phone_send`, the two mark calls and the counts) are owner and manager; a front
desk is refused 42501, which `StaffCapability.usePhone` mirrors so the entry is
not offered. `phone_set_opt_out` is the owner's alone
(`StaffCapability.managePhoneOptOuts`). The call log and the opt-out list are
read straight from `sim_calls` and `sms_opt_outs` (RLS), and call forwarding,
delivery reports and the SIM's own settings stay on the web console: they queue
commands to the modem.

The two card RPCs landed with `TASKS.md`'s "RFID cards" (2026-10-12). Both are
security invoker, so RLS (`jwt_can_serve_members()`) decides who may run them.
The door itself is `rfid_check_in`, which is SECURITY DEFINER, granted to
`service_role` only, and called by the `rfid-check` edge function on behalf of
a reader. It is **never callable from a client** -- this app included -- and is
listed here only so nobody goes looking.

The four printed-card-stock RPCs (`next_free_card_no`, `link_card_stock_uid`,
`assign_card_stock_to_member`, `set_card_stock_status`) are the Cards
destination's calls (`TASKS.md`, "2.0 parity programme", Task 3.1); the reads
are the `card_stock_overview` and `member_card_holders` views, and the staff
role is checked in the database, not here (`manageCards` only hides the
destination). A refusal -- "Card 0004 is in someone's hand; revoke it first",
"That chip is card 0007" -- is the database's own sentence and is shown as
written. Numbering a run of cards and the designer stay on the web console:
they end in a print-shop PDF.

`adjust_membership_discount` is the console's "Adjust price" (`20260920120200`),
added to this app by 2.0 parity Task 6.2. It is security invoker and refuses
anyone but an owner or the membership's branch manager with `42501`; the
price can only come down, never below what has been collected, and the
subtotal and `price_paisa` never move -- the discount and the invoice total do.
`MembershipActionPanel` offers it to `StaffCapability.manageMembers` only, which
is a courtesy: the RPC is the gate.

The notification block landed on 2026-09-12 with `TASKS.md`'s "Notifications
parity"; the four announcement RPCs on 2026-09-18 with "Announcements". Three of
them are deliberately *not* callable from any client and are listed here only so
nobody goes looking: `notification_credential` (the Vault token itself),
`resolve_notification_template` (SECURITY DEFINER, for the cron sweeps, which
hold no claims) and `announcement_audience` (it takes an org id as an argument,
so a grant would hand any caller another gym's phone numbers).

All four announcement RPCs guard on `jwt_can_announce()` — owner, manager and a
front desk that has a branch of its own. That predicate is what
`StaffCapability.sendAnnouncement` transcribes; the Dart set is a copy of the
database's rule and never the source of it.

**Gym schedule (2.0 parity Task 5.1).** `add_org_holiday(p_on_date date, p_name text)` and
`remove_org_holiday(p_id uuid)` write the `org_holidays` table (clients have no write grant on it);
the weekly days off are `set_org_setting('weekly_off', '[6]')`, ISO weekdays 1 Monday to 7 Sunday.
Owner and manager may call all three, and `weekly_off` is the one `set_org_setting` key a manager may
set. Staff read `org_holidays` directly. `StaffCapability.manageGymSchedule` transcribes that pair.

**Send now (2.0 parity Task 5.2).** `send_now_preview(p_event notification_event)` returns
`{total, recent, no_number, can_send, sample_name, sample_body}` and
`send_notification_now(p_event, p_include_recent boolean default false)` returns
`{queued, no_number, skipped_recent}`. Owner only (`42501`, "Only an owner can send this by hand"), SMS
only, and only for `renewal_reminder`, `dues_reminder`, `birthday_greeting` and `visitor_follow_up`
(`kSendNowEvents`). Postgres picks the people and renders each message; the app only shows the count
and the sample. The sheet's "try it on one number" reuses `send_announcement_test`. The button
lives in the wording editor beside "Save wording" (one per event, as the console), not on the rule
rows: the RPCs render the saved wording, so the sheet warns when the wording box has unsaved text.

Seventeen of these, plus the fourteen notification RPCs above and the four
notification tables behind them, now have a **second consumer**. Changing an argument list or
a returned shape breaks a shipped app that updates on a store's schedule rather
than on deploy; the corresponding note lives in
`../logfitness_saas/TASKS.md`. Adding an argument with a default is safe;
reordering or renaming is not.

`daily_collection`, `daily_collection_summary` and `daily_collection_detail` take
`(p_on date default null, p_branch_ids uuid[] default null, p_to date default null)`
(`20261103100000_daily_collection_date_range.sql`): the window is `p_on .. coalesce(p_to, p_on)`,
both ends inclusive and both the org's own days, and omitting both is the org's today. The app
sends `p_to` only for a real range and never defaults `p_on` from the phone's clock. The "Who came"
log and a member's Attendance tab read `attendance_detail` directly, paged by keyset on
`(checked_in_at desc, id desc)`; `member_overview.last_visit_on` is the newest visit's day.

`current_staff()` is read instead of the `staff` table, because a fresh session may carry no
claims yet. (`current_member()` exists upstream but is the LOG Fitness app's; this app no longer
calls it.)

**Claims contract.** The Supabase access-token hook injects `{org_id, branch_ids[]}` plus a
principal marker: `staff_role` (and `staff_id`) for staff, `member_id` for members. It does **not**
set a `role` claim — that one belongs to PostgREST, which reads it to choose the Postgres role for
the request, and overwriting it breaks every authenticated call. Principal type is therefore read
off which marker is present, never off `role`.
The client reads them off the session, not off a table. A session created before the principal
row is linked carries no claims; the web console solves this with a link route plus a
refresh marker, and the app must handle the analogous state rather than looping.

**Not-yet-linked contract.** A session exists in three states and the app must render all three
without looping:

| State | How it is detected | Where it lands |
| --- | --- | --- |
| No session | `sessionProvider` is null | `/login` |
| Signed in, not linked | Session present, no `member_id` / `staff_role` claim, and `current_staff()` returns nothing | `/link` — claims a staff invitation via `link_staff_account()` (as the console's `/auth/link` does), then refreshes the session so claims arrive. No staff row for the email → signed out with the staff-only sentence |
| Linked staff | `staff_role` claim, or `current_staff()` returns a row | Staff shell |
| Member | `member_id` claim | Signed out with "Gym Tross is for gym staff. Members, use the LOG Fitness app." |

`current_staff()` is a security-definer RPC precisely so it can be read before claims exist. Linking only takes effect after `refreshSession()`, so the link step must
refresh once and then re-evaluate rather than redirect blindly — the web console solves the same
problem with `/auth/link` plus a short-lived refresh marker cookie, and the app carries a marker in
memory for the same reason. An account that refreshes and still has no claims stays on `/link` with
an explanation; it never bounces.

**Formatting inputs.** `orgs.currency` (default `NPR`) and `orgs.timezone` (default
`Asia/Kathmandu`) drive all money and date rendering. Mirror `../logfitness_saas/lib/format.ts`
as a Dart formatter; do not change formatting behaviour on the database side.

---

## 6. Conventions

**Files.** Layer-first, with a module axis inside each layer — the Dart analogue of the web
console's `lib/db/<module>.ts` / `lib/validation/<module>.ts` split, not folder-per-feature.

```
lib/main.dart
lib/app/                  router, theme, role shell, bootstrap
lib/supabase/             client, session, claims
lib/data/<module>/        repository + generated models
                          (members, memberships, payments, plans,
                           classes, attendance, visitors)
lib/domain/               formatters, enums, shared value types
lib/features/<module>/    screens, widgets, controllers
test/                     mirrors lib/ one-to-one
```

A repository is the only thing that touches `supabase`. Controllers call repositories; widgets
call controllers. A widget that builds a PostgREST query is a review failure.

**Naming.** Postgres stays `snake_case` plural. Dart is `lowerCamelCase` for members,
`UpperCamelCase` for types, `snake_case.dart` for filenames. Generated `*.g.dart` and
`*.freezed.dart` are committed. Riverpod providers are named for what they provide, not for
their mechanism — `currentMemberProvider`, not `memberFutureProvider`.

**Git.** Branch off `main` per phase task. Conventional Commits. No secrets in the tree —
Supabase URL and publishable key arrive via `--dart-define`, and any `.env` is gitignored.
Remote: `https://github.com/D-Raj-Grg/logfitness_flutter.git`.

---

## 7. Delivery phases

Ordered and sequential. Do not skip ahead without an explicit instruction.

0. **Backend prerequisites** — member RLS, `current_member()`, member invite + link flow, QR token and push Edge Functions. Lives in `logfitness_saas`; blocks everything here.
1. **App foundation** — scaffold, repo, lints, Supabase client, router skeleton, Riverpod root, generated models, money formatter, CI.
2. **Auth and role shell** — staff email/password, member invite accept + email/password, claims handling, the role router, session persistence.
3. **Member app** — plan and dues, payment history, QR check-in, class browsing and booking, push. *Removed 2026-12-10: members moved to the LOG Fitness app; Gym Tross is staff-only.*
4. **Staff front desk** — scan check-in, manual fallback, collect payment, walk-in signup, renewals, today's collection.
5. **Staff member management** — search, detail, freeze/cancel/reactivate, arrears, refunds, branch switcher.
6. **Staff reports and admin** — read-only reports, plan catalog view, schedule view. Web console stays primary.
7. **Release** — icons, store pipelines, crash reporting, versioning, review prerequisites.

---

## 8. Out of scope for v1

Card-on-file and Stripe recurring billing · member web self-service · POS and inventory ·
payroll and HR · biometric hardware · workout program builder · exercise library ·
body-composition tracking · marketing and CRM · accounting integrations · offline-first write
sync · chain administration on mobile (timetable editing, staff CRUD, plan catalog CRUD).

---

## 9. Current state (2026-09-05)

- **Phases 0, 1 and 2 are complete.** 85 tests pass, `flutter analyze` and
  `dart run custom_lint` are clean, and the debug APK builds.
- Phase 0 landed upstream in `logfitness_saas`: `invite_member` / `link_member_account` /
  `current_member`, member claims from the access-token hook, member-scope RLS with negative
  tests, QR mint/verify as Postgres RPCs, the class schema with self-booking and waitlist
  promotion, and `device_tokens` plus a `push-fanout` function.
- Phase 1: pinned SDK, stack deps, strict lints, Supabase client with the session in the
  keychain, Riverpod root, generated models and enums, money and date formatters, theme, CI.
- Phase 2: one login for both principals, the invite deep link and set-password screen, the
  link step, the not-linked screen, and a role router driven by `principalProvider`.
- Two things are built but unverifiable from this machine, both needing the Supabase
  dashboard: the deep-link redirect URL (`com.gymtross.app://login-callback`)
  must be added to Auth → URL Configuration, and `FCM_SERVICE_ACCOUNT_JSON` must be set before
  push can send anything.
- `path_provider_foundation` is pinned to 2.4.1 and Android `compileSdk` to 36 — see TASKS.md
  **Discovered** for why.
- Supabase project ref: `hefptanjhwxcuhikuhwd`, shared with the web console.

*(Historical, 2026-09-05. Superseded 2026-12-10: the member app was built here, then moved to
the separate LOG Fitness app; Gym Tross is staff-only. See §1 and `TASKS.md`.)*

## 10. Open questions

- Nepali-language UI at launch, or English-only? (Written when members used this app; they now use the LOG Fitness app.) Partly answered by the notification work: **message** wording is already bilingual, because `notification_templates` is keyed by locale and the app renders whatever `org_notification_locale` resolves to. The app's own chrome is still English.
- Is the home branch binding for billing, or can any branch collect a renewal? Determines whether the staff shell needs a branch picker at payment time.
- How much staff parity actually belongs on mobile? Phases 5 and 6 are scoped on an assumption that can be revisited.
- Push provider: FCM directly, or OneSignal? Affects the Edge Function fanout contract upstream. Deferred again on 2026-09-12: the SMS/Viber/email half of notifications shipped without it, because that half needs no Firebase project, no native configuration and no `FCM_SERVICE_ACCOUNT_JSON` — all three of which push still waits on.
- Do trainers get PT-session tooling in v1, or is the trainer shell read-only?
- Phone OTP login for members — moot here since 2026-12-10 (members use the LOG Fitness app).
