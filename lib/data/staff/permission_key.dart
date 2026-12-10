// The permission catalogue, mirrored from `public.permissions` and from the
// console's `PERMISSION_KEYS` (`logfitness_saas/lib/permissions.ts`).
//
// WHY AN ENUM, AND WHY IT IS TOLERANT
//
// A gym's roles carry permission keys (migration
// `20261210100000_staff_permissions.sql`), resolved for the signed-in staff
// member by `get_my_permissions()`. Every gate in the app names a key, so the
// keys are an enum: a typo is a compile error, not a gate that is silently
// never satisfied.
//
// Unlike the Postgres enums (`postgres_enums.dart`), an unknown key is NOT an
// error. The catalogue is a table, and the backend adds rows ahead of the app
// (`phone.reply` arrived a migration after the rest). The console drops keys it
// does not know (`getMyPermissions` filters on `PERMISSION_KEYS`), and so does
// [PermissionKey.parseAll]: a key this build has no gate for changes nothing.
//
// Keep this list in sync with the console's by hand; diff it with
// `select key from permissions order by key`.
enum PermissionKey {
  checkinView('checkin.view'),
  checkinUse('checkin.use'),
  visitorsView('visitors.view'),
  visitorsManage('visitors.manage'),
  membersView('members.view'),
  membersEdit('members.edit'),
  membersDelete('members.delete'),
  membersMessage('members.message'),
  membersPin('members.pin'),
  membersAppInvite('members.app_invite'),
  membersAppInviteBulk('members.app_invite_bulk'),
  paymentsView('payments.view'),
  paymentsCollect('payments.collect'),
  paymentsRefund('payments.refund'),
  paymentsReverse('payments.reverse'),
  membershipsFreeze('memberships.freeze'),
  membershipsCancel('memberships.cancel'),
  membershipsAdjust('memberships.adjust'),
  cardsView('cards.view'),
  cardsNumbering('cards.numbering'),
  cardsDesigner('cards.designer'),
  classesView('classes.view'),
  classesBook('classes.book'),
  classesManage('classes.manage'),
  ptView('pt.view'),
  trainerSessionsView('trainer_sessions.view'),
  plansCreate('plans.create'),
  plansManage('plans.manage'),
  reportsView('reports.view'),
  announcementsSend('announcements.send'),
  notificationsView('notifications.view'),
  phoneView('phone.view'),
  phoneReply('phone.reply'),
  phoneSend('phone.send'),
  staffView('staff.view'),
  staffEdit('staff.edit'),
  rolesManage('roles.manage'),
  branchesManage('branches.manage'),
  settingsGeneral('settings.general'),
  settingsFees('settings.fees'),
  settingsNotifications('settings.notifications'),
  settingsSchedule('settings.schedule'),
  settingsDevices('settings.devices');

  const PermissionKey(this.wire);

  /// The key as `public.permissions.key` spells it.
  final String wire;

  static final Map<String, PermissionKey> _byWire = <String, PermissionKey>{
    for (final PermissionKey key in PermissionKey.values) key.wire: key,
  };

  /// The key [wire] names, or `null` for one this build does not know.
  static PermissionKey? tryParse(String wire) => _byWire[wire];

  /// Every key in [wires] this build knows; the rest are dropped, as the
  /// console's `getMyPermissions` drops them.
  static Set<PermissionKey> parseAll(Iterable<Object?> wires) =>
      <PermissionKey>{
        for (final Object? wire in wires)
          if (wire is String && _byWire[wire] != null) _byWire[wire]!,
      };
}
