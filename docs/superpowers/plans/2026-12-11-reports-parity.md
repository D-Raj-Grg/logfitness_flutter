# Reports parity with the web console

Source of truth: `logfitness_saas` origin/main, `app/(app)/reports/**`,
`components/reports/**`, `lib/reports/period.ts`,
`app/api/reports/[report]/csv`.

Gate: the Reports destination needs `viewBranchReports` (`reports.view`,
owner and manager), as every web reports page does. Branch scope is
`BranchScope.effectiveBranchIds` (the web's `resolveBranchScope`). Dates are
the gym's calendar days (`todayInOrgTimezone`); which day a payment or visit
belongs to is decided in SQL.

| Report | Data | Extra gate |
|---|---|---|
| Overview (home) | `reports_overview` | member rows open with `members.view`; walk-ins with `visitors.view`; dues link with `payments.view` |
| Revenue | `revenue_report` (period, plus the same number of days before) | |
| Membership movement | `membership_movement` | |
| Attendance | `attendance_trend` + `attendance` rows (paged) | "who came" needs `checkin.view` |
| Plan mix | `plan_mix` (share recomputed per branch) | |
| Absent members | `absent_members` (14/30/60/90 days, band filter) | opening a member needs `members.view` |
| Trainer utilization | `trainer_utilization` | |
| Arrears | `arrears_report` (existing screen, gains CSV) | `payments.view` |
| Daily collection | link to the Collection destination | `payments.view` |

Period picker: today, last 7, last 30 (default), this month, custom; group by
day, week, month. A backwards range is swapped.

CSV: same columns, values and file names as the web route, built from the rows
on screen, shared with `share_plus`.

Layout: `lib/data/reports/` (models, repository), `lib/features/reports/`
(period, calculations, CSV, charts, screens). Charts are custom painters and
bars, each with its numbers listed.
