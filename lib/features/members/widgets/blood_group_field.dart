// Blood group picker, shared by the register and edit member forms.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/domain/validation/member_details.dart';

/// "Not specified" plus the eight groups `members.blood_group` allows. Null
/// means not specified, and is what gets sent.
class BloodGroupField extends StatelessWidget {
  const BloodGroupField({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String? value;
  final ValueChanged<String?> onChanged;

  static const Key fieldKey = ValueKey<String>('member-blood-group');

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      key: fieldKey,
      initialValue: value,
      // Expanded so "Not specified" ellipsises rather than overflowing at a
      // large text size on a narrow phone.
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Blood group'),
      hint: const Text('Not specified', overflow: TextOverflow.ellipsis),
      items: <DropdownMenuItem<String?>>[
        const DropdownMenuItem<String?>(
          child: Text('Not specified', overflow: TextOverflow.ellipsis),
        ),
        for (final String group in kBloodGroups)
          DropdownMenuItem<String?>(value: group, child: Text(group)),
      ],
      onChanged: onChanged,
    );
  }
}
