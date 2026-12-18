// Editing a member's details.
//
// Deliberately close to the register form's fields, minus the sale and minus
// the photo. What it adds is the one field registration does not carry:
// notification consent.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/member_details.dart';
import 'package:logfitness_flutter/domain/validation/phone_number.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/members/member_labels.dart';
import 'package:logfitness_flutter/features/members/widgets/blood_group_field.dart';
import 'package:logfitness_flutter/features/members/widgets/member_photo_field.dart';
import 'package:logfitness_flutter/features/members/widgets/sale_form_kit.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

class MemberEditScreen extends ConsumerStatefulWidget {
  const MemberEditScreen({required this.member, super.key});

  final Member member;

  @override
  ConsumerState<MemberEditScreen> createState() => _MemberEditScreenState();
}

class _MemberEditScreenState extends ConsumerState<MemberEditScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  late final TextEditingController _name = TextEditingController(
    text: widget.member.fullName,
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.member.phone,
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.member.email ?? '',
  );
  late final TextEditingController _address = TextEditingController(
    text: widget.member.address ?? '',
  );
  late final TextEditingController _emergencyName = TextEditingController(
    text: widget.member.emergencyContactName ?? '',
  );
  late final TextEditingController _emergencyPhone = TextEditingController(
    text: widget.member.emergencyContactPhone ?? '',
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.member.notes ?? '',
  );
  late final TextEditingController _profession = TextEditingController(
    text: widget.member.profession ?? '',
  );

  late MemberGender? _gender = widget.member.gender;
  // Only offered if it is one the column allows; anything else (there should
  // be nothing else) shows as not specified rather than crashing the dropdown.
  late String? _bloodGroup = kBloodGroups.contains(widget.member.bloodGroup)
      ? widget.member.bloodGroup
      : null;
  late DateTime? _dateOfBirth = widget.member.dateOfBirth;
  late String _branchId = widget.member.homeBranchId;
  late bool _optOut = widget.member.notificationsOptOut;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _phone,
      _email,
      _address,
      _emergencyName,
      _emergencyPhone,
      _notes,
      _profession,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(branchScopeProvider);
    final names = ref.watch(branchNamesProvider);
    final saving = ref.watch(memberAdminProvider);

    // The member's current home branch stays offered even when this session
    // does not cover it: an edit form that silently moved someone to a branch
    // the editor happens to work at would be a data change nobody asked for.
    final options = <String>{
      ..._branchIdOptions(scope.options),
      _branchId,
    }.toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: Text('Edit ${widget.member.fullName}')),
      bottomNavigationBar: SaleSummaryBar(
        submitKey: const ValueKey<String>('member-edit-save'),
        submitLabel: 'Save changes',
        busy: saving,
        onSubmit: _save,
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(Brand.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Uploads on pick rather than on Save: the member already
              // exists, so a failed upload costs the photo and nothing else.
              MemberPhotoField(member: widget.member),
              sectionGap,
              FormSection(
                title: 'Who',
                children: <Widget>[
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (String? v) => (v?.trim().isEmpty ?? true)
                        ? 'Enter the member’s name.'
                        : null,
                  ),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                      helperText:
                          'How we find them again. Each phone is used once at '
                          'this gym.',
                      helperMaxLines: 2,
                    ),
                    validator: (String? v) => (v?.trim().isEmpty ?? true)
                        ? 'Enter a phone number.'
                        : phoneNumberError(v),
                  ),
                  if (options.length > 1)
                    DropdownButtonFormField<String>(
                      initialValue: _branchId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Home branch',
                      ),
                      items: <DropdownMenuItem<String>>[
                        for (final String id in options)
                          DropdownMenuItem<String>(
                            value: id,
                            child: Text(
                              names[id] ?? 'Branch ${id.substring(0, 8)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (String? v) =>
                          setState(() => _branchId = v ?? _branchId),
                    ),
                  PlainDateField(
                    label: 'Date of birth',
                    value: _dateOfBirth,
                    initialYearsBack: 25,
                    onPick: (DateTime? v) => setState(() => _dateOfBirth = v),
                  ),
                  DropdownButtonFormField<MemberGender>(
                    initialValue: _gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: <DropdownMenuItem<MemberGender>>[
                      for (final MemberGender g in MemberGender.values)
                        DropdownMenuItem<MemberGender>(
                          value: g,
                          child: Text(memberGenderLabel(g)),
                        ),
                    ],
                    onChanged: (MemberGender? v) => setState(() => _gender = v),
                  ),
                  TextFormField(
                    key: const ValueKey<String>('member-edit-profession'),
                    controller: _profession,
                    maxLength: kProfessionMaxLength,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Profession',
                      counterText: '',
                    ),
                    validator: professionError,
                  ),
                  BloodGroupField(
                    value: _bloodGroup,
                    onChanged: (String? v) => setState(() => _bloodGroup = v),
                  ),
                ],
              ),
              sectionGap,
              FormSection(
                title: 'Contact',
                children: <Widget>[
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  TextFormField(
                    controller: _address,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                ],
              ),
              sectionGap,
              FormSection(
                title: 'Emergency contact',
                children: <Widget>[
                  TextFormField(
                    controller: _emergencyName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  TextFormField(
                    controller: _emergencyPhone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                ],
              ),
              sectionGap,
              FormSection(
                title: 'Notes and messages',
                children: <Widget>[
                  TextFormField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  SwitchListTile(
                    key: const ValueKey<String>('member-notifications-opt-out'),
                    contentPadding: EdgeInsets.zero,
                    value: _optOut,
                    onChanged: (bool v) => setState(() => _optOut = v),
                    title: const Text('No automated messages'),
                    // Consent, checked by every enqueue job upstream. Sending
                    // automated SMS with no way to stop is not shippable,
                    // which is why this field exists at all.
                    subtitle: const Text(
                      'Stops renewal reminders, dues chases and birthday '
                      'greetings',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Brand.spaceMd),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _branchIdOptions(List<String> options) => options;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) {
      return;
    }

    final outcome = await ref
        .read(memberAdminProvider.notifier)
        .save(
          memberId: widget.member.id,
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
          homeBranchId: _branchId,
          notificationsOptOut: _optOut,
          email: _blankToNull(_email.text),
          dateOfBirth: _dateOfBirth,
          gender: _gender,
          address: _blankToNull(_address.text),
          emergencyContactName: _blankToNull(_emergencyName.text),
          emergencyContactPhone: _blankToNull(_emergencyPhone.text),
          notes: _blankToNull(_notes.text),
          profession: _blankToNull(_profession.text),
          bloodGroup: _bloodGroup,
        );

    if (!mounted) {
      return;
    }

    switch (outcome) {
      case MemberAdminSucceeded():
        Navigator.of(context).pop(true);
      case MemberAdminFailed(:final failure):
        // The form keeps everything typed.
        showFailureSnackBar(context, failure);
    }
  }

  static String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
