// Access levels for free-mix custom roles (2026-12-17): the console's
// `levelFor()` / `manageableLevels()`, which mirror `staff_role_level()` and
// `can_manage_role()` in the database.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';

void main() {
  const List<StaffRole> all = <StaffRole>[
    StaffRole.owner,
    StaffRole.manager,
    StaffRole.frontDesk,
    StaffRole.trainer,
  ];
  const List<StaffRole> deskUp = <StaffRole>[
    StaffRole.owner,
    StaffRole.manager,
    StaffRole.frontDesk,
  ];
  const List<StaffRole> managerUp = <StaffRole>[
    StaffRole.owner,
    StaffRole.manager,
  ];

  group('roleLevelFor', () {
    test('trainer and front desk keys together are front desk level', () {
      expect(roleLevelFor(<List<StaffRole>>[all, deskUp]), StaffRole.frontDesk);
    });

    test('keys every level may hold are trainer level', () {
      expect(roleLevelFor(<List<StaffRole>>[all, all]), StaffRole.trainer);
    });

    test('one manager key makes it manager level', () {
      expect(
        roleLevelFor(<List<StaffRole>>[all, deskUp, managerUp]),
        StaffRole.manager,
      );
    });

    test('an owner-only key has no level', () {
      expect(
        roleLevelFor(<List<StaffRole>>[
          all,
          <StaffRole>[StaffRole.owner],
        ]),
        isNull,
      );
    });
  });

  test('manageableLevels: strictly below your own', () {
    expect(manageableLevels(StaffRole.owner), <StaffRole>[
      StaffRole.manager,
      StaffRole.frontDesk,
      StaffRole.trainer,
    ]);
    expect(manageableLevels(StaffRole.manager), <StaffRole>[
      StaffRole.frontDesk,
      StaffRole.trainer,
    ]);
    expect(manageableLevels(StaffRole.frontDesk), isEmpty);
    expect(manageableLevels(null), isEmpty);
  });
}
