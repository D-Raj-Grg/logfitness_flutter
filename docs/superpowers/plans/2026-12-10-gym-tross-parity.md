# Gym Tross Parity (everything shipped since 2026-10-26) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the Gym Tross staff app (`logfitness_flutter`) level with every staff-facing backend/console feature shipped in `logfitness_saas` since 2026-10-26, starting with an urgent fix for the broken notification log.

**Architecture:** No backend work expected — every RPC/table below already exists in production. Each feature is a vertical slice in the app's existing style: freezed model → repository mirroring the console's `lib/db/*.ts` (same function names, same RPCs, `guardFailures` + `rpcParams`) → plain `Notifier` controller returning sealed Succeeded/Failed → screen/sheet using `lib/features/common/*` widgets → capability gate in `staff_capabilities.dart`. Ships as a series of small releases (one per phase), not one big bang.

**Tech Stack:** Flutter 3.38.7 / Dart 3.10.7, Riverpod 3.1 (+codegen for repository providers), freezed + json_serializable, supabase_flutter, go_router (shell routes only), hand-written fakes for tests.

**Spec:** No separate spec doc. Sources of truth, executors read the relevant one per task:
- Backend inventory (this plan's §Feature Reference, compiled 2026-12-10 from `logfitness_saas/CHANGELOG.md`, `TASKS.md`, migrations `>= 20261026*`, console code).
- Console code paths named in each task (`/Users/almighty/Local Sites/Log/logfitness_saas/...`) — copy labels and error copy word for word.
- `logfitness_flutter/CLAUDE.md`, `PLANNING.md`, `TASKS.md` (read first every session).

## Global Constraints

- App has no SQL and no migrations. If a task needs a backend change, stop and add it to `logfitness_saas/TASKS.md` instead.
- RLS is the tenant boundary; never filter by `org_id` in Dart as security.
- Never write `members.status`. Financial history append-only. Money = `int` paisa; decimal only in formatter.
- Never reorder/rename RPC args; only add args that have defaults.
- Repositories mirror console `lib/db/*.ts` one-for-one: same function name, same RPC, same params.
- User-facing labels and error copy copied verbatim from the console component named in the task.
- Every new file starts with the project's "why" header comment.
- Models: freezed + `@JsonSerializable(fieldRename: FieldRename.snake)`; date columns use `@PlainDateConverter()` / `@NullablePlainDateConverter()`; RPC date args via `plainDateToWire`.
- `.g.dart` / `.freezed.dart` committed; after any model/enum change run `dart run build_runner build` and commit output (CI fails on stale generated code).
- Merge gate per task: `flutter analyze`, `dart run custom_lint`, `flutter test` all clean.
- PINs never logged, never put in URLs, never kept in state after the sheet closes; generated PIN shown once.
- Polling, not realtime (app has no realtime today): request lists refresh on open + pull-to-refresh + 45 s timer while the screen is visible (console fallback interval).
- **Release (owner, 2026-12-10): ONE release, version 2.0.0, at the very end (Task 7.1).** No intermediate version bumps or store uploads; every "release x.y" / "Ship" / "bump" step inside Phases 0–5 is replaced by: commit only. Store upload and any production backend deploy need owner OK at the end.
- All work on branch `feat/v2` (worktree `.claude/worktrees/v2`, based on `main`). No per-phase PRs; one PR at the end.
- Tick `TASKS.md` items as each task lands; also tick the matching item in `logfitness_saas/TASKS.md` (separate commit in that repo).

## Review Focus

1. **Unknown enum value from a newer backend** (e.g. a future `notification_event`) → list still renders, row shows "Other", no "Something went wrong". Test owned by Task 0.1.
2. **Branch-scoped manager/front desk acting on another branch's member** → server refuses with 42501; app shows the console's refusal sentence, not a crash, and the list doesn't optimistically drop the row. Test in Tasks 3.1, 4.1, 4.3.
3. **Freeze offered where server refuses** (`freeze_enabled=false`, plan `freeze_days=0`, already frozen once) → Freeze button hidden/disabled with the console's `freezeLine()` reason. Test in Task 2.1.
4. **App-booked visitor not yet arrived** → message/SMS actions hidden; no call to `send_visitor_notification`. Test in Task 2.4.
5. **Generated PIN after sheet dismissed / app backgrounded** → PIN gone from state; reopening shows "PIN set <date>" only. Test in Task 4.2.

---

## Phase 0 — Hotfix: notification log crash (release 1.5.1 off `main`, ship today)

**Why first:** production has 126 messages with `provider='device_sim'`, 69 `app_invite`, 1 `app_invite_android`, 1 `pin_reset`. Gym Tross decodes with `$enumDecode` → `ArgumentError` → the whole delivery log page and member message history show "Something went wrong". Branch `fix/notification-enums` from `main` (not from fees branch) so it can ship without the fees cutover.

### Task 0.1: New enum values + tolerant decoding for notification enums

**Decision (owner approved 2026-12-10):** add every new value properly AND fall back to "Other" for anything unknown. PLANNING §3/§5 says unknown values fail loudly; this changes that rule *for notification event/provider only* — a delivery log must never die because the server learned a new message type. Other enums keep failing loudly.

**Files:**
- Modify: `lib/domain/enums/postgres_enums.dart` (`NotificationEvent`, `NotificationProviderKind`)
- Modify: `lib/data/notifications/notification_message.dart`, `notification_rule.dart`, `notification_template.dart`, `notification_provider.dart` (add `@JsonKey(unknownEnumValue: ...)` on enum fields)
- Modify: `lib/features/notifications/notification_labels.dart` (`notificationEventLabel`, `notificationEventShort`, `notificationGatewayLabel`)
- Modify: `lib/features/notifications/widgets/notification_filter_sheet.dart` (skip `unknown`)
- Modify: `lib/features/settings/notifications/rules_form.dart` (`notificationRuleTitle`), `template_editor.dart` (`kTemplateVariables` for new events: same variables as console `app_invite`/`pin_reset` templates incl. `{{pin}}`, `{{link}}`)
- Modify: `lib/features/settings/notifications/gateway_form.dart` (exclude `device_sim` and `unknown` from creatable gateways — SIM is configured from the console)
- Modify: `PLANNING.md` §3/§5 (record the exception)
- Regenerate: the four notification `.g.dart` files
- Test: `test/domain/enums/postgres_enums_test.dart`, `test/data/notifications/notification_message_test.dart` (create if absent), `test/features/notifications/notification_log_controller_test.dart`

**Interfaces:**
- Produces: `NotificationEvent.{pinReset('pin_reset'), appInvite('app_invite'), appInviteIos('app_invite_ios'), appInviteAndroid('app_invite_android'), unknown('unknown')}`; `NotificationProviderKind.{deviceSim('device_sim'), unknown('unknown')}`. `unknown.toDb()` throws `StateError` (never sent to server). `NotificationEvent.selectable` = `values` minus `unknown` (used by filter sheet and template lists).

- [ ] **Step 1: Write failing tests**
  - enum test: `NotificationEvent` carries exactly the 17 DB values + `unknown`; `NotificationProviderKind` carries 8 DB values + `unknown` (DB lists: event = `renewal_reminder,dues_reminder,birthday_greeting,staff_invite,test_message,custom_message,visitor_welcome,visitor_follow_up,announcement,member_welcome,payment_received,dues_cleared,membership_renewed,pin_reset,app_invite,app_invite_ios,app_invite_android`; provider = `sparrow_sms,aakash_sms,viber_business,resend_email,custom_http,log_only,smspasal_sms,device_sim`).
  - `NotificationMessage.fromJson({... 'event': 'pin_reset', 'provider': 'device_sim'})` decodes; `'event': 'brand_new_event'` → `NotificationEvent.unknown`; `'provider': 'carrier_pigeon'` → `NotificationProviderKind.unknown`.
  - log controller: repo returns a page with one `unknown` row and one normal row → state is `AsyncData` with 2 rows.
  - labels: `notificationEventLabel(NotificationEvent.pinReset)` == console label (copy from `logfitness_saas/lib/notifications/labels.ts` or wherever console defines event labels — grep `pin_reset` in `logfitness_saas/lib` and `components/notifications`); `notificationGatewayLabel(deviceSim)` == console label for `device_sim`; `unknown` → `'Other'`.
- [ ] **Step 2: Run `flutter test test/domain/enums test/data/notifications test/features/notifications` → FAIL**
- [ ] **Step 3: Implement** enum values, `@JsonKey(unknownEnumValue: …)` on every notification model enum field, `fromDb` returns `unknown` for these two enums only, labels in every exhaustive switch, filter/template lists use `selectable`.
- [ ] **Step 4: `dart run build_runner build` then `flutter analyze && dart run custom_lint && flutter test` → all PASS** (note: TASKS records one pre-existing red owner test in `staff_capabilities_test.dart`; if still red, fix or record — do not ignore silently).
- [ ] **Step 5: Commit** `fix(notifications): decode pin_reset, app_invite*, device_sim; tolerate unknown values`

### Task 0.2: Ship 1.5.1

- [ ] Check real shipped build in App Store Connect (see memory `gym-tross-ios-release`) → `scripts/bump_version.sh patch --shipped <N>`.
- [ ] `scripts/release_ios_testflight.sh --upload` (env/local.json must be present — build 8 froze without it); `scripts/release_android_internal.sh --upload` if Play is set up.
- [ ] Manual check on device against prod: Messages → delivery log scrolls past SIM-sent and app-invite rows; a member who got an invite opens message history.
- [ ] PR `fix/notification-enums` → `main`, merge after CI green. Update `TASKS.md` (Discovered) and `logfitness_saas/TASKS.md` item "NotificationEvent lacks pin_reset/app_invite*".

---

## Phase 1 — Fees catalogue lands (release 1.6.0)

### Task 1.1: Rebase and verify `feat/fees-catalogue`

**Files:** whole branch (65881bf); `lib/data/fees/fee.dart`.
- [ ] Rebase `feat/fees-catalogue` onto `main` (after Phase 0 merge); resolve `postgres_enums.dart` conflicts; regenerate.
- [ ] Convert `lib/data/fees/fee.dart` from hand-written `@immutable` + `fromRow` to freezed/json_serializable (project rule). Keep public API (`Fee` fields, `FeeSetup`) unchanged; existing fee tests must pass untouched.
- [ ] Verify against live backend: `sale_fees(p_plan_id, p_is_first)` row shape `(fee_id, name, charge_rule, charged_paisa, waived_paisa, sort_order)` equals `plan_pricing.dart` `saleFees` mirror — add test `saleFees mirrors sale_fees for once vs every_sale, first vs repeat sale` using the cases in `logfitness_saas/supabase/tests/*fee*` (grep).
- [ ] Gates green → commit `refactor(fees): freezed Fee model`.

### Task 1.2: Release 1.6.0 + cutover hand-off

- [ ] `bump_version.sh minor --shipped <N>`; TestFlight + Play internal.
- [ ] PR → main, merge. Tick Gym Tross TASKS "Fees catalogue" release item.
- [ ] Tell owner: cutover (`orgs.fee_catalogue_enabled = true` for LOG) may run only after every LOG staff device has 1.6.0 — this is the blocker in `logfitness_saas/TASKS.md`. Do not flip it from this plan.

---

## Phase 2 — Daily desk correctness (release 1.7.0)

Things the app does today but does *wrong/stale* against the new backend.

### Task 2.0: Side menu (drawer) navigation

**Decision (owner, 2026-12-10):** too many destinations for bottom bar + "More". Top-left menu button opens a sidebar; tapping an item closes the sidebar automatically, then opens that screen. Done first in Phase 2 because Phases 2–5 add Who came, Cards, Requests, Staff, Phone.

**Files:**
- Modify: `lib/features/staff/staff_shell.dart` — `Scaffold(drawer: StaffDrawer(...))`; `AppBar` leading = menu icon (`Icons.menu`, tooltip "Menu"); keep bottom `NavigationBar` with the first four visible daily destinations (thumb reach at the desk); remove the "More" overflow page.
- Create: `lib/features/staff/staff_drawer.dart` — Material 3 `NavigationDrawer`: header (gym name + logged-in staff name + role + branch switcher), then sections from `StaffDestination.group` (Daily / Insight / Account), each item with optional badge count (`int? Function(WidgetRef)` hook on `StaffDestination`, null = no badge); `onDestinationSelected` → `Navigator.pop(context)` (closes drawer) then select destination; Sign out at the bottom.
- Modify: `lib/features/staff/staff_destinations.dart` — drop `alwaysOverflow`; add `badge` hook field.
- Test: `test/features/staff/staff_shell_test.dart` — tap menu → drawer open; tap "Visitors" → drawer closed (`scaffoldState.isDrawerOpen == false`) and Visitors screen shown; trainer drawer lists only trainer-visible destinations; badge renders count when hook returns > 0.

- [ ] Tests → implement → gates → commit `feat(shell): side menu drawer, auto-close on select`.

### Task 2.1: Freeze — 7-day cap, plan perk, on/off switch, resume date

**Console source:** `components/memberships/membership-status-forms.tsx`, `member-action-panel.tsx` `freezeLine()`, `lib/db/memberships.ts` (`freezeMembership`, `listFreezesForMember`), `lib/db/orgs.ts` `getFreezeEnabled`, plans form "Free freeze days".

**Files:**
- Modify: `lib/data/memberships/membership.dart` (+`frozenUntil` `DateTime?`, `freezeDays` `int`), `membership_rpc_results.dart` (`FreezeMembershipResult` + `frozenUntil`, `days`), `memberships_repository.dart` (`freezeMembership(id, {notes, frozenUntil})` sends `p_frozen_until`; new `listFreezesForMember(memberId)` reading `membership_freezes`)
- Create: `lib/data/memberships/membership_freeze.dart` (freezed row of `membership_freezes`)
- Modify: `lib/data/members/member_overview.dart` (+`freezeAvailable` `int?`, `lastVisitOn`, `cardNo` — `cardNo` also used in Phase 3)
- Modify: `lib/data/orgs/orgs_repository.dart` (+`getFreezeEnabled()` — missing key means `true`)
- Create: `lib/features/memberships/freeze_line.dart` — `String freezeLine({required bool orgEnabled, required Membership m, required bool alreadyFrozen})` returning console strings: "Turned off" / "Not on this plan" / "Used: N days, <date>" / "N days, once it starts" / "N days available"
- Modify: `lib/features/memberships/membership_action_panel.dart`, `membership_actions_controller.dart` (freeze sheet: fixed N days, preview "Active again <date>. End date moves A → B.", note presets Travelling / Injury / Medical leave / Exams, button "Freeze N days"; show "Frozen N days, M left" + "Resumes <date>" on frozen membership)
- Modify: `lib/features/members/*` list row menu — hide Freeze unless `freezeAvailable > 0`
- Modify: `lib/features/settings/catalogue/plan_form_screen.dart` (+"Free freeze days" 0–30, helper copy "0 means this plan cannot be frozen. A member can freeze once, for at most 7 days.")
- Modify: `lib/features/settings/preferences/*` (+owner switch `freeze_enabled` via `set_org_setting`, console label from `org-preferences-form.tsx`)
- Create: Freezes section on member detail (list from `listFreezesForMember`)
- Test: `test/features/memberships/freeze_line_test.dart`, update `membership_actions_test`, `plan_form` tests, `member_overview` decode test

- [ ] Tests first: `freezeLine` table test covering all 5 strings; controller passes `p_frozen_until = today+N` where N = `min(7, freezeDays)`; server refusal "A freeze on this plan can last at most % days" shown verbatim; Freeze hidden when `freezeAvailable == 0` or org disabled.
- [ ] Implement → regenerate → gates → commit `feat(memberships): freeze cap, plan freeze days, on/off switch`.

### Task 2.2: Check-out as a setting

**Console source:** `components/settings/org-preferences-form.tsx` ("Record when members leave (check-out)"), `lib/db/orgs.ts` `getTrackCheckOut`.
**Files:** `orgs_repository.dart` (+`getTrackCheckOut()` missing → false), provider `trackCheckOutProvider`; `lib/features/attendance/*` (hide Check out, "In the gym now", Out/Duration columns when false); preferences screen owner switch.
- [ ] Tests: attendance console with `trackCheckOut=false` has no Check out button and no in-gym roster; `true` restores today's UI.
- [ ] Implement → gates → commit `feat(attendance): honour track_check_out setting`.

### Task 2.3: Collection date range + last visit + attendance paging

**Console source:** `app/(app)/payments/page.tsx`, `lib/db/payments.ts`, `app/(app)/check-in/history/page.tsx` + `lib/db/attendance.ts` `listAttendance`, `lib/db/member-attendance.ts`.
**Files:** `payments_repository.dart` `dailyCollection({on, to, branchIds})` (+`p_to`), `collection_sheet_screen.dart` (From/To + chips Today / Last 7 / Last 30; summary groups by `on_date`); member list/detail show `lastVisitOn` ("Last visit"); new "Who came" screen under Check-in (date filter, keyset paging on `attendance_detail`); member Attendance tab paged with true total.
- [ ] Tests: `dailyCollection(on: d1, to: d2)` sends `p_on`, `p_to` as wire dates and omits both when null; chip "Last 7" sets on = today-6, to = today (org today, not device — reuse existing org-today helper).
- [ ] Implement → gates → commit `feat(payments): collection date range; who came; last visit`.

### Task 2.4: Visit requests from the member app

**Console source:** `components/visitors/visitors-table.tsx`, `visitor-row-actions.tsx`, `lib/db/visitors.ts` (`markVisitorArrived`, `listAppBookingHints`, `countNewAppBookings`).
**Files:** `lib/data/visitors/visitor.dart` (+`source` 'desk'|'app', `arrivedAt`), `visitors_repository.dart` (+`markVisitorArrived(id)` → `mark_visitor_arrived`, +`countNewAppBookings`, +`listAppBookingHints`), visitor log (App badge, "Wants to visit {date}" / "Wanted to visit", "From app" filter sorted waiting-first then soonest), visitor detail (Arrived button for desk+; hide SMS/message actions while `source=='app' && arrivedAt==null`), Visitors tab badge = new app bookings.
- [ ] Tests: app booking not arrived → no message action rendered and controller never calls `sendVisitorNotification`; Arrived refusal strings shown verbatim; hints "Matches member M00xxx" / "Visited before".
- [ ] Implement → gates → commit `feat(visitors): app visit requests, arrived, hints`.

### Task 2.5: Notification log upgrades for SIM SMS

**Console source:** `components/notifications/sms-route-banner.tsx`, notifications table "Via" column + delivery ticks, `notification-row-actions.tsx` (`pinKind`: "A PIN text cannot be sent again. Send the member a new PIN instead."; Send new invite / Send new PIN on cancelled/failed PIN rows).
**Files:** `notification_message.dart` (+`route`, `deviceId`, `simAttempts`, `deliveryStatus`, `deliveredAt`), log row (Via: SIM / gateway; ✓ sent, ✓✓ delivered), retry hidden on `pin_reset`/`app_invite*` rows with console sentence; read-only route banner from `sms_route` setting.
- [ ] Tests: pin-kind failed row shows no Retry and shows "Send new PIN" (wired in Phase 4; until then hidden behind capability); delivered row shows double tick.
- [ ] Implement → gates → commit → release 1.7.0 (bump minor, TestFlight, Play, PR merge).

---

## Phase 3 — Cards (release 1.8.0)

### Task 3.1: Card stock on phone (printed numbers)

**Console source:** `app/(app)/cards/page.tsx`, `components/cards/{card-stock-table,card-holders-table,assign-card-dialog,link-uid-dialog,stock-status-dialog,card-uid-picker}.tsx`, `lib/db/card-stock.ts`.
**Files:**
- Create: `lib/data/cards/card_stock.dart`, `card_holder.dart` (view `member_card_holders`, `card_kind` printed/old/none), `card_stock_repository.dart` mirroring `lib/db/card-stock.ts`: `listCardStock`, `listCardHolders`, `nextFreeCardNo` (`next_free_card_no`), `linkCardStockUid(cardNo, uid)`, `assignCardStockToMember(memberId, cardNo, {uid, replace})`, `setCardStockStatus(cardNo, status, {reason})`
- Modify: `postgres_enums.dart` (+`CardStockStatus` free/lost/retired, loud-fail rule applies)
- Create: `lib/features/cards/cards_screen.dart` (tabs: Stock, In use; search by number), `assign_card_sheet.dart` (printed number first, then chip from "Recent unknown cards" or typed UID — reuse `unassignedCardScansProvider`), `stock_status_sheet.dart` (lost/retired need reason)
- Modify: member card sheet/admin panel: show `NO. 0004` (`format_card_no` rules: 4-digit zero pad), assign by printed number; member search matches card number (`card_no.eq.N` when query is numeric)
- Modify: `staff_destinations.dart` (+Cards, desk+, group daily, overflow)
- Test: repo param tests, `formatCardNo(4) == '0004'`, sheet refusal copy ("Card % has no chip linked yet. Tap it on a reader or type its UID.", "Card % is in someone's hand; revoke it first")
- [ ] Tests → implement → regenerate → gates → commit `feat(cards): card stock, assign by printed number, lost/retired`.
- Out of scope: card designer, create range (desktop PDF) — show "Print new cards from the web console" hint for owner/manager.

### Task 3.2: Staff cards + staff attendance

**Console source:** `components/staff/staff-card-access.tsx`, `staff-activity-tabs.tsx`, `app/(app)/staff/[id]/page.tsx`, `lib/db/staff-cards.ts`, `staff-attendance.ts`, `staff-activity.ts`.
**Files:** create `lib/data/staff/staff_card.dart`, `staff_cards_repository.dart` (`assignStaffCard(staffId, uid, {replace})`, `revokeStaffCard(staffId, reason)`, `liveStaffCard`), `staff_attendance_repository.dart` (`staffAttendanceSummary(staffId, {from, to})` → freezed `StaffAttendanceSummary` with 8 fields incl. `forgottenShiftsInRange`, list `staff_attendance_detail`); create `lib/features/staff/staff_list_screen.dart` + `staff_detail_screen.dart` (owner/manager; Door card tile mirroring `member_card_sheet.dart`; Attendance tab with date filter) if no staff screen exists yet — check `lib/features/staff` first; new capability `manageStaffCards` (owner, manager) with RLS predicate in doc comment.
- [ ] Tests: capability matrix; error copy verbatim ("A card UID is 8 to 20 hex characters", "Activate this person before giving them a card", …); revoke requires reason.
- [ ] Implement → gates → commit.

### Task 3.3: Staff administration (invite, status, branches, roles)

**Decision (owner, 2026-12-10):** staff administration comes to the app. Update `CLAUDE.md` "Scope discipline" (remove "inviting staff, setting roles and branch assignments" from console-only; creating branches stays console-only unless asked) and `PLANNING.md` in the same commit.

**Console source:** `app/(app)/staff/actions.ts` (`inviteStaff` L37, `setStaffStatus` L155, `updateStaffAssignment` L215, `resetStaffPassword` L301), `lib/db/staff.ts`, `app/(app)/staff/page.tsx`, `[id]/page.tsx`, validation schemas `inviteStaffSchema` / `updateStaffAssignmentSchema`, `assignableRoles()`.
**Mechanism (verified):** invite/status/assignment are plain RLS writes on `staff` (insert with `status:'invited'`, `invited_by`) followed by the `staff_invite` notification via existing `enqueue_notification` RPC with `dedupeKey: staff_invite:<id>`. Password reset uses `auth.admin` (service role) → **not portable**; needs a backend Edge Function.

**Files:** `lib/data/staff/staff_member.dart` (freezed: id, full_name, email, phone, role, branch_ids, status, invited_at, accepted_at, created_at; `StaffStatus` enum invited/active/inactive), `staff_repository.dart` mirroring `lib/db/staff.ts` + actions (`listStaff`, `getStaff`, `inviteStaff(...)`, `setStaffStatus(id, status)`, `updateStaffAssignment(id, {role, branchIds})`), `lib/domain/validation/staff_form.dart` (copy zod rules), `lib/features/staff_admin/{staff_list_screen,staff_detail_screen,invite_staff_sheet,staff_assignment_sheet}.dart`; `assignableRoles(myRole)` port; capability `manageStaff` (owner; manager within own branches — copy exact RLS predicate into doc comment). Staff detail hosts Task 3.2's door card + attendance tabs.
- [ ] Tests: "You cannot give someone that role." when manager tries owner/manager; success copy "<name> was invited and an email is on its way to <email>." vs "…They can sign up with <email> to get in."; RLS refusal surfaced verbatim; deactivating yourself refused client-side with console copy.
- [ ] Implement → gates → commit `feat(staff): invite, status, role and branch assignment`.

### Task 3.4 (backend first): Staff password reset
- [ ] In `logfitness_saas`: add TASKS item, then Edge Function `staff-password-reset` (JWT-verified caller; same checks as `resetStaffPassword`: caller owner/manager over target's branches; uses service role `auth.admin`), tests, deploy via MCP; PR in saas.
- [ ] In app: `staffRepository.resetStaffPassword(staffId, …)` via `functions.invoke('staff-password-reset')`; "Reset password" on staff detail.
- [ ] Gates → commit → release 1.8.0.

---

## Phase 4 — Member app support at the desk (release 1.9.0)

### Task 4.1: Renewal requests

**Console source:** `app/(app)/members/requests/page.tsx`, `components/members/renewal-request-actions.tsx`, `member-renewal-requests.tsx`, `renewal-requests-badge.tsx`, `lib/db/renewal-requests.ts`.
**Files:** `lib/data/requests/renewal_request.dart`, `renewal_requests_repository.dart` (`listRenewalRequests({status})`, `handleRenewalRequest(id, status, {note})` → `handle_renewal_request`; status only done/rejected), enum `RenewalRequestStatus`; create `lib/features/requests/requests_screen.dart` (tabs Renewals / PIN resets), profile panel, badge on Members tab (count pending), 45 s poll while visible.
- [ ] Tests: "Typed on the page: …", "asked N×", Mark done / Reject with "Note (optional)", "This request was already %" verbatim; poll timer cancelled on dispose.
- [ ] Implement → gates → commit.

### Task 4.2: Member PIN controls

**Console source:** `components/members/member-pin-controls.tsx`, `app/(app)/members/[id]/pin-actions.ts`, `lib/db/member-pin.ts`.
**Files:** `lib/data/members/member_pin_repository.dart` (`setMemberPin(memberId, {pin})`, `clearMemberPin`, `memberPinStatus` → freezed `MemberPinStatus{hasPin, lockedUntil, setAt}`, `sendMemberPinSms(memberId)` → `{to}`); `lib/features/members/member_pin_sheet.dart` ("No PIN" / "PIN set <date>" / "Locked until …"; Generate new PIN shown once + Copy PIN; Set custom PIN (`^[0-9]{6}$`, "A PIN is exactly 6 digits"); Send new PIN; Remove PIN); capability `managePins` = desk+ (hidden for trainer).
- [ ] Tests: generated PIN absent from controller state after sheet dispose (Review Focus 5); custom PIN validation; trainer sees no PIN row; `FLAG_SECURE`/iOS screenshot not required (console doesn't) — skip.
- [ ] Implement → gates → commit.

### Task 4.3: Forgot-PIN requests

**Console source:** `components/members/pin-reset-request-actions.tsx`, dashboard `PinResetRequestsPanel`, `lib/db/pin-reset-requests.ts`, `app/(app)/members/pin-reset-actions.ts`.
**Files:** `pin_reset_request.dart`, `pin_reset_requests_repository.dart` (`list…`, `handlePinResetRequest(id)` → dismiss, `pinMessagesWaiting({branchIds})`), enum `PinResetRequestStatus`; PIN resets tab in requests screen: Send new PIN (disabled "No phone on the record"), Hand over at desk (opens 4.2 generate), Dismiss; combined badge = renewals + pin resets; wire Phase 2.5 "Send new PIN" row action.
- [ ] Tests: error copy "This member has no mobile number to text. Give them a PIN at the desk instead." and "SMS is not set up for this gym…"; dismissed request leaves list after refresh.
- [ ] Implement → gates → commit.

### Task 4.4: App invites + who is on the app

**Console source:** `components/members/member-app-access.tsx`, `member-app-log.tsx`, `app/(app)/members/app-invite-actions.ts`, `lib/db/app-invite.ts`, `lib/db/members.ts` `appStateForMembers`.
**Files:** `app_invite_repository.dart` (`appInvitePreview(memberId, format, {customBody, channel})`, `inviteMemberToApp(memberId, {channel, format, customBody})`, `appInviteBulkCount(audience, {channel})`, `inviteMembersToAppBulk(...)`); member model +`appInvitedAt`, `appInvitedVia`, `appFirstLoginAt`, `appLastLoginAt`; "Mobile app" row: Not invited yet / Invited / Signed in → "Invite to the app" / "Send new invite"; invite sheet: format page/ios/android/custom, live preview from `app_invite_preview`, warning "Sending makes a new PIN. Their old PIN stops working."; custom text validation (`{{pin}}` alone, ≤480 chars, no links) shown from preview `problem`; App activity section; list chips "On app" / "Invited"; bulk invite (owner/manager) with counts.
- [ ] Tests: preview `problem` blocks Send; bulk shows eligible / no_contact / recently_invited / on_app; result `{sent, skipped, failed, first_error}` summarised.
- [ ] Implement → gates → commit → release 1.9.0.

---

## Phase 5 — Owner/manager extras (release 1.10.0)

### Task 5.1: Gym schedule
Console: `app/(app)/settings/schedule/*`, `components/settings/gym-schedule-forms.tsx`, `lib/db/org-schedule.ts`. Files: `org_schedule_repository.dart` (`addOrgHoliday(date, name)`, `removeOrgHoliday(id)`, weekly_off via `set_org_setting('weekly_off', '[6]')`), `lib/features/settings/schedule/schedule_screen.dart`; owner+manager.
- [ ] Tests → implement → commit.

### Task 5.2: Send now
Console: `components/notifications/send-now-dialog.tsx`. Files: notifications repo `sendNowPreview(event)`, `sendNotificationNow(event, {includeRecent})`; button on rule rows for renewal/dues/birthday/visitor follow-up; owner only.
- [ ] Tests → implement → commit.

### Task 5.3: Phone inbox (SIM SMS + calls)
Console: `app/(app)/phone/*`, `components/phone/*`, `lib/db/phone.ts`. Files: `phone_repository.dart` (`phoneConversations({search, limit})`, `phoneThread(msisdn)`, `phoneMarkRead`, `phoneMarkCallsSeen`, `phoneUnreadCounts`, `phoneSend(to, body)`, `phoneSetOptOut` owner only); `lib/features/phone/{inbox_screen,thread_screen}.dart`; destination "Phone" owner+manager with unread badge (poll). Forwarding / delivery-report toggles / SIM settings stay console-only.
- [ ] Tests: send validation copy ("Enter a Nepali mobile number (98XXXXXXXX)", "Write a message first", "A message is at most 1000 characters"); thread marks read on open.
- [ ] Implement → gates → commit → release 1.10.0.

---

## Phase 6 — Cleanup

### Task 6.1: Drop the member side of Gym Tross completely
**Decision (owner, 2026-12-10):** Gym Tross is staff-only (owner / manager / front desk / trainer). Members use `logfitness_membership_flutter`.
- [ ] Delete `lib/features/member/**`, the `/member` route and redirect branch in `lib/app/router.dart`, member-only data/providers (`current_member`, `link_member_account`, member QR mint, class booking for members, member payments views) and their tests. Keep anything staff screens still use (grep before deleting).
- [ ] `principalProvider`: a signed-in non-staff account → signed out with "Gym Tross is for gym staff. Members, use the LOG Fitness app." (no link fetch needed).
- [ ] Remove member wording from login/link screens, store listing (`docs/STORE_LISTING.md`), `PLANNING.md`, `CLAUDE.md`.
- [ ] Test: member-only principal never reaches a shell; staff flow unchanged.
- [ ] Tick member-app TASKS "Gym Tross cleanup".

### Task 6.2: Adjust price (open since 2026-09-20)
Mirror console "Adjust price" (grep `adjust` in `logfitness_saas/components/memberships` + `lib/db/memberships.ts` for the RPC). Tests → implement → commit.

### Task 6.3: Docs + release hygiene
Update `PLANNING.md` §5 RPC list, `TASKS.md`, store listing "What's new" per release; save memory note.

---

## Phase 7 — Release 2.0

### Task 7.1: Version 2.0.0 and release build
- [ ] Check real shipped build number (memory `gym-tross-ios-release`, App Store Connect); `scripts/bump_version.sh major --shipped <N>` → `2.0.0+<N+1>`.
- [ ] Full gates (`build_runner`, `analyze`, `custom_lint`, `test`).
- [ ] Build IPA (`scripts/release_ios_testflight.sh` without `--upload`) and signed AAB (`scripts/release_android_internal.sh` without `--upload`) to prove they build. Upload only with owner OK.
- [ ] `docs/STORE_LISTING.md` "What's new in 2.0"; CHANGELOG/TASKS updated.

## Explicitly out of scope (console/desktop only)
Card designer + PDF printing, create card range, public balance page, SIM modem settings/device commands/call forwarding, member-app APK upload & app link settings, firmware.

## Feature Reference (backend contracts, verified 2026-12-10)
See the research summary recorded with this plan's PR description; the key signatures are inlined in each task above. Dropped/changed since 2026-10-13: `daily_collection*` (+`p_to`), `freeze_membership` (+`p_frozen_until`, returns `frozen_until`, `days`), `staff_attendance_summary` (+`forgotten_shifts_in_range`), `member_overview` (+`last_visit_on`, `card_no`, `freeze_available`), `visitor_message_target` refuses un-arrived app bookings, `notification_messages` RLS hides PIN rows until final.
