// Walk-in registration, with the sale in the same breath.
//
// Field-for-field with the console's member form, photo included. The photo
// is only held until `register_member` returns and uploaded after it, through
// the same `setPhoto` the profile uses, so a failed upload can never cost the
// member or the payment taken with them — it costs the photo, with a Retry.
//
// Money is integer paisa in `int`. Rupees are converted exactly once, here at
// the input boundary, with `toPaisa`. Nothing downstream sees a double.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/plans/membership_plan.dart';
import 'package:logfitness_flutter/data/fees/fees_repository.dart'
    show FeeSetup;
import 'package:logfitness_flutter/data/photos/member_photos_repository.dart'
    show kAllowedPhotoTypes, kMaxPhotoBytes;
import 'package:logfitness_flutter/data/plans/plans_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/domain/format/plan_pricing.dart';
import 'package:logfitness_flutter/domain/validation/member_details.dart';
import 'package:logfitness_flutter/domain/validation/phone_number.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/payment_status_choice.dart';
import 'package:logfitness_flutter/features/common/picker_field.dart';
import 'package:logfitness_flutter/features/members/member_labels.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/members/register_member_controller.dart';
import 'package:logfitness_flutter/features/members/widgets/blood_group_field.dart';
import 'package:logfitness_flutter/features/members/widgets/member_photo_field.dart'
    show kUnsupportedPhotoFailure, photoContentTypeFor;
import 'package:logfitness_flutter/features/members/widgets/register_photo_button.dart';
import 'package:logfitness_flutter/features/members/widgets/sale_form_kit.dart';
import 'package:logfitness_flutter/features/settings/catalogue/fee_providers.dart';
// Only the reference rule: `paymentMethodLabel` lives in `member_labels.dart`
// and both libraries export it.
import 'package:logfitness_flutter/features/payments/payment_formatting.dart'
    show methodNeedsReference;
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// Plans sellable at one branch.
final branchPlansProvider = FutureProvider.family<List<MembershipPlan>, String>(
  (ref, String branchId) {
    return ref.watch(plansRepositoryProvider).listPlansForBranch(branchId);
  },
);

class RegisterMemberScreen extends ConsumerStatefulWidget {
  const RegisterMemberScreen({
    this.prefillName,
    this.prefillPhone,
    this.visitorId,
    this.picker,
    super.key,
  });

  final String? prefillName;
  final String? prefillPhone;

  /// The walk-in this registration came from. When set, a successful
  /// registration also points that visitor row at the new member — the
  /// console's own member form takes a `visitorId` for exactly this.
  final String? visitorId;

  /// Injectable so a widget test never reaches for a camera.
  final ImagePicker? picker;

  @override
  ConsumerState<RegisterMemberScreen> createState() =>
      _RegisterMemberScreenState();
}

class _RegisterMemberScreenState extends ConsumerState<RegisterMemberScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  late final TextEditingController _name = TextEditingController(
    text: widget.prefillName ?? '',
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.prefillPhone ?? '',
  );
  final TextEditingController _email = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _emergencyName = TextEditingController();
  final TextEditingController _emergencyPhone = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _profession = TextEditingController();
  final TextEditingController _discount = TextEditingController();
  final TextEditingController _amountPaid = TextEditingController();
  final TextEditingController _reference = TextEditingController();
  final TextEditingController _discountNote = TextEditingController();

  MemberGender? _gender;
  String? _bloodGroup;
  DateTime? _dateOfBirth;
  String? _branchId;

  /// What the desk set the "Sell a plan now" switch to; null until they touch
  /// it. See [_sellPlan].
  bool? _sellPlanChoice;
  MembershipPlan? _plan;
  PaymentStatus _payment = PaymentStatus.full;
  DiscountReason? _discountReason;
  PaymentMethod _method = PaymentMethod.cash;
  DateTime? _startDate;

  /// The picked photo, held until the member exists. See the file header.
  Uint8List? _photoBytes;
  String _photoType = 'image/jpeg';
  bool _uploadingPhoto = false;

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
      _discount,
      _amountPaid,
      _reference,
      _discountNote,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Whether the sale is on. On by default: almost everyone registered at the
  /// desk buys a plan in the same breath. The one exception is a branch that
  /// sells no plans at all, where it starts off, since there is nothing to
  /// sell. Once the desk flips the switch, their choice wins.
  bool get _sellPlan {
    final bool? choice = _sellPlanChoice;
    if (choice != null) {
      return choice;
    }
    final String? branchId = _branchId;
    if (branchId == null) {
      return true;
    }
    final List<MembershipPlan>? rows = ref
        .read(branchPlansProvider(branchId))
        .value;
    return rows == null || rows.isNotEmpty;
  }

  /// The console's `canSell` (`payments.collect`). Without it the RPC refuses
  /// the whole registration if a plan comes with it, so none is offered or
  /// sent.
  bool get _canSell => ref
      .read(staffCapabilitiesProvider)
      .contains(StaffCapability.renewMembership);

  int get _discountPaisa => _parsePaisa(_discount.text);
  int get _amountPaidPaisa => _parsePaisa(_amountPaid.text);

  /// Rupees to paisa, exactly once. An unparseable entry is treated as zero
  /// here and refused by the validator, so no half-parsed number reaches the
  /// RPC.
  int _parsePaisa(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 0;
    }
    try {
      return toPaisa(trimmed);
    } on FormatException {
      return 0;
    }
  }

  /// What a member being registered pays in fees. A registration is always the
  /// member's first membership, so every once-fee applies
  /// (`renew_membership` charges it on a member's first membership, and this is
  /// that membership).
  ///
  /// Never quotes from a guess: with no setup read there is nothing to quote,
  /// and the plan picker is not offered until there is (see [_planFields]), so
  /// a plan is never chosen before the fees are known.
  FeeQuote _quoteFor(MembershipPlan? plan) {
    final FeeSetup? setup = ref.read(feeSetupProvider).value;
    if (setup == null) {
      return FeeQuote.none;
    }
    return feeQuote(
      plan: plan,
      fees: setup.fees,
      catalogueEnabled: setup.catalogueEnabled,
      standardSignupFeePaisa: setup.standardSignupFeePaisa,
      isFirstMembership: true,
    );
  }

  /// The price before the discount: the plan plus the fees it carries.
  int get _grossPaisa {
    final plan = _plan;
    return plan == null ? 0 : plan.pricePaisa + _quoteFor(plan).chargedPaisa;
  }

  /// The discount that is actually sent.
  ///
  /// Clamped, because the RPC raises `Discount cannot exceed the price` rather
  /// than clamping it itself — the console's form clamps for the same reason.
  /// Sending the typed figure turned a mistyped discount into a refused
  /// registration instead of a corrected number.
  int get _discountAppliedPaisa {
    final int typed = _discountPaisa;
    return typed > _grossPaisa ? _grossPaisa : typed;
  }

  int get _totalPaisa => _grossPaisa - _discountAppliedPaisa;

  /// What is actually being recorded as received. Unpaid sends nothing at
  /// all, and a typed amount never exceeds the total — the RPC refuses a
  /// payment above the due, and the summary must not promise one either.
  int get _paidPaisa {
    if (_payment == PaymentStatus.unpaid) {
      return 0;
    }
    final int paid = _amountPaidPaisa;
    return paid > _totalPaisa ? _totalPaisa : paid;
  }

  int get _duePaisa {
    final due = _totalPaisa - _paidPaisa;
    return due < 0 ? 0 : due;
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(branchScopeProvider);
    final names = ref.watch(branchNamesProvider);
    final saving = ref.watch(registerMemberProvider);

    // Watched here, not first read when a plan is picked: the fees must be
    // loaded (and kept loaded) before a plan can be quoted, so the plan picker
    // waits for them. If a later read changes the fees under a plan already
    // chosen, the "paid in full" amount is refilled, so the figure the desk sees
    // and the figure the RPC charges cannot disagree.
    final AsyncValue<FeeSetup> feeSetup = ref.watch(feeSetupProvider);
    ref.listen<AsyncValue<FeeSetup>>(feeSetupProvider, (
      _,
      AsyncValue<FeeSetup> next,
    ) {
      if (next.hasValue &&
          _sellPlan &&
          _plan != null &&
          _payment == PaymentStatus.full) {
        setState(_fillFullAmount);
      }
    });

    final options = scope.options;
    _branchId ??=
        scope.selectedBranchId ?? (options.length == 1 ? options.single : null);

    final plans = _branchId == null
        ? const AsyncValue<List<MembershipPlan>>.data(<MembershipPlan>[])
        : ref.watch(branchPlansProvider(_branchId!));

    final MembershipPlan? plan = _plan;
    final bool canSell = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.renewMembership);
    final bool selling = canSell && _sellPlan;

    // A sale that cannot be quoted or has nothing to sell cannot be recorded,
    // so the button is off -- and the bar says why, beside it, rather than
    // leaving a dead button to puzzle over. Registering without a plan needs
    // neither fees nor plans, so turning the sale off always frees it.
    final String? saleBlocked = selling
        ? _saleBlockedReason(feeSetup, plans)
        : null;

    final SaleFigures figures = SaleFigures(
      emptyHint:
          saleBlocked ??
          (selling
              ? 'Pick a plan to see the total.'
              : 'Registering without a membership.'),
      headline: selling && plan != null
          ? '${plan.name} · ${planTermLabel(plan)}'
          : null,
      detail: selling && plan != null && _startDate != null
          ? 'Starts ${formatPlainDate(_startDate!)}'
          : null,
      totalPaisa: selling && plan != null ? _totalPaisa : null,
      paidPaisa: _paidPaisa,
      duePaisa: _duePaisa,
      lines: selling && plan != null ? _summaryLines(plan) : const [],
    );

    // Held while the photo uploads after registering: leaving now would drop
    // the result (the success line, the photo's Retry, the member id this
    // screen returns). The upload gives up on its own after
    // `kPhotoUploadTimeout`, so the desk is never stuck here.
    return PopScope<Object?>(
      canPop: !_uploadingPhoto,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Saving the photo. This takes a moment.'),
            ),
          );
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.visitorId == null ? 'Register a member' : 'Register walk-in',
          ),
        ),
        bottomNavigationBar: SaleSummaryBar(
          submitKey: const ValueKey<String>('register-submit'),
          submitLabel: selling ? 'Register and sell plan' : 'Register member',
          busy: saving || _uploadingPhoto,
          onSubmit: saleBlocked != null ? null : _submit,
          figures: figures,
        ),
        body: Form(
          key: _form,
          // A scroll view over a column, not a lazy ListView: every field stays
          // mounted, so `Form.validate()` reaches all of them however far down
          // the desk has scrolled.
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(Brand.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FormSection(
                  title: 'Who',
                  children: <Widget>[
                    RegisterPhotoButton(
                      bytes: _photoBytes,
                      uploading: _uploadingPhoto,
                      enabled: !saving,
                      onChoose: _choosePhoto,
                    ),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const <String>[AutofillHints.name],
                      decoration: const InputDecoration(labelText: 'Full name'),
                      validator: (String? v) => (v?.trim().isEmpty ?? true)
                          ? 'Enter the member’s name.'
                          : null,
                    ),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const <String>[
                        AutofillHints.telephoneNumber,
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        // The identity anchor: unique per org, and how a returning
                        // member is found (PLANNING.md §5).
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
                        onChanged: (String? value) => setState(() {
                          _branchId = value;
                          // The plan list is per branch, so a branch change
                          // invalidates a plan chosen at the previous one.
                          _plan = null;
                        }),
                        validator: (String? v) =>
                            v == null ? 'Pick a home branch.' : null,
                      ),
                  ],
                ),
                const SizedBox(height: Brand.spaceMd),
                // Everything the desk can skip at the counter and fill in later.
                Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    key: const ValueKey<String>('register-more-details'),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(
                      bottom: Brand.spaceSm,
                    ),
                    title: const Text('More details'),
                    subtitle: const Text(
                      'Email, birthday, profession, blood group, emergency '
                      'contact. All optional.',
                    ),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: Brand.spaceSm),
                      FormSection(
                        title: 'Contact',
                        children: <Widget>[
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const <String>[AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                          ),
                          TextFormField(
                            controller: _address,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Address',
                            ),
                          ),
                        ],
                      ),
                      sectionGap,
                      FormSection(
                        title: 'About them',
                        children: <Widget>[
                          PlainDateField(
                            label: 'Date of birth',
                            value: _dateOfBirth,
                            initialYearsBack: 25,
                            onPick: (DateTime? picked) =>
                                setState(() => _dateOfBirth = picked),
                          ),
                          DropdownButtonFormField<MemberGender>(
                            initialValue: _gender,
                            decoration: const InputDecoration(
                              labelText: 'Gender',
                            ),
                            items: <DropdownMenuItem<MemberGender>>[
                              for (final MemberGender g in MemberGender.values)
                                DropdownMenuItem<MemberGender>(
                                  value: g,
                                  child: Text(memberGenderLabel(g)),
                                ),
                            ],
                            onChanged: (MemberGender? v) =>
                                setState(() => _gender = v),
                          ),
                          TextFormField(
                            key: const ValueKey<String>('register-profession'),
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
                            onChanged: (String? v) =>
                                setState(() => _bloodGroup = v),
                          ),
                          TextFormField(
                            controller: _notes,
                            minLines: 2,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Notes',
                            ),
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
                            decoration: const InputDecoration(
                              labelText: 'Name',
                            ),
                          ),
                          TextFormField(
                            controller: _emergencyPhone,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (canSell) ...<Widget>[
                  sectionGap,
                  FormSection(
                    title: 'Membership',
                    children: <Widget>[
                      SwitchListTile(
                        key: const ValueKey<String>('register-sell-plan'),
                        contentPadding: EdgeInsets.zero,
                        value: _sellPlan,
                        onChanged: (bool value) => setState(() {
                          _sellPlanChoice = value;
                          if (!value) {
                            // A null plan registers only, and the RPC refuses money
                            // or a start date without one — so turning the sale off
                            // has to clear the sale, not just hide it.
                            _plan = null;
                            _discount.clear();
                            _discountReason = null;
                            _discountNote.clear();
                            _amountPaid.clear();
                            _reference.clear();
                            _startDate = null;
                            _payment = PaymentStatus.full;
                          }
                        }),
                        title: const Text('Sell a plan now'),
                        subtitle: Text(
                          _sellPlan
                              ? 'Turn off to register without a membership'
                              : 'Registering without a membership',
                        ),
                      ),
                      if (_sellPlan) ..._planFields(plans, feeSetup),
                    ],
                  ),
                ],
                if (selling && plan != null) ...<Widget>[
                  sectionGap,
                  FormSection(title: 'Payment', children: _paymentFields()),
                ],
                sectionGap,
                SaleSummarySection(figures: figures),
                const SizedBox(height: Brand.spaceMd),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Why the sale cannot be recorded right now, in the words the bar shows
  /// beside the disabled button; null when it can be (or a plan just has not
  /// been picked yet, which the submit itself explains).
  String? _saleBlockedReason(
    AsyncValue<FeeSetup> feeSetup,
    AsyncValue<List<MembershipPlan>> plans,
  ) {
    if (feeSetup.hasError && !feeSetup.hasValue) {
      return "Fees didn't load. Try again above, or turn the sale off.";
    }
    if (!feeSetup.hasValue) {
      return 'Reading the fees…';
    }
    if (_branchId == null) {
      return null;
    }
    if (plans.hasError && !plans.hasValue) {
      return "Plans didn't load. Try again above, or turn the sale off.";
    }
    if (!plans.hasValue) {
      return 'Reading the plans…';
    }
    if (plans.value!.isEmpty) {
      return 'No plans on sale at this branch. Turn the sale off to register.';
    }
    return null;
  }

  List<SummaryLine> _summaryLines(MembershipPlan plan) {
    // A member being registered has never paid a fee, so every once-fee
    // applies -- no equivalent of the renew form's isFirstMembership flag is
    // needed here. `build` watches the setup, so the lines follow the catalogue
    // when it is read again.
    final FeeQuote quote = _quoteFor(plan);
    return <SummaryLine>[
      SummaryLine(plan.name, plan.pricePaisa),
      for (final SaleFee fee in quote.rows) ...<SummaryLine>[
        if (fee.chargedPaisa > 0) SummaryLine(fee.name, fee.chargedPaisa),
        // A fee taken back off is a memo: it nets to nothing and leaves the
        // total alone. It is shown so the desk can say out loud what the
        // invoice will print.
        if (fee.waivedPaisa > 0) ...<SummaryLine>[
          SummaryLine(fee.name, fee.waivedPaisa),
          SummaryLine('${fee.name} off', fee.waivedPaisa, negative: true),
        ],
      ],
      if (_discountAppliedPaisa > 0)
        SummaryLine('Discount', _discountAppliedPaisa, negative: true),
    ];
  }

  List<Widget> _planFields(
    AsyncValue<List<MembershipPlan>> plans,
    AsyncValue<FeeSetup> feeSetup,
  ) {
    // No plan can be offered, and so none quoted, until the fees are read: on a
    // catalogue org the legacy joining fee is not what the RPC charges. A failed
    // read says so and can be retried, like the plan list below.
    if (!feeSetup.hasValue) {
      return <Widget>[
        feeSetup.when(
          loading: () => const SkeletonRows(count: 2, horizontalPadding: 0),
          error: (Object error, StackTrace stackTrace) {
            final AppFailure failure = mapError(error, stackTrace);
            return FormProblem(
              message: failure.message,
              onRetry: failure.isRefusal
                  ? null
                  : () => ref.invalidate(feeSetupProvider),
            );
          },
          data: (_) => const SizedBox.shrink(),
        ),
      ];
    }
    return <Widget>[
      plans.when(
        loading: () => const SkeletonRows(count: 2, horizontalPadding: 0),
        // A plan list that failed to load must not look like a gym with no
        // plans — that would push the desk into registering without a sale.
        error: (Object error, StackTrace stackTrace) => FormProblem(
          message: mapError(error, stackTrace).message,
          onRetry: mapError(error, stackTrace).isRefusal
              ? null
              : () => ref.invalidate(branchPlansProvider(_branchId!)),
        ),
        // Two ways the list is legitimately empty, and neither should be
        // rendered as a picker with nothing in it: the branch is not chosen
        // yet (nothing was queried), and the branch genuinely sells nothing.
        data: (List<MembershipPlan> rows) => _branchId == null
            ? const FormNote('Pick a home branch to see its plans.')
            : rows.isEmpty
            ? const FormNote(
                'No plans are on sale at this branch. Add one on the web '
                'console, or turn the sale off and register only.',
              )
            : PickerField<MembershipPlan>(
                // Keyed by branch: a FormField keeps its own value after the
                // first build, so switching branch — which clears `_plan`
                // because the catalogue is per branch — has to rebuild the
                // field rather than leave the old plan's name sitting in it.
                key: ValueKey<String>('register-plan-$_branchId'),
                label: 'Plan',
                sheetTitle: 'Pick a plan',
                hint: 'Pick a plan',
                value: _plan,
                options: <PickerOption<MembershipPlan>>[
                  for (final MembershipPlan plan in rows)
                    PickerOption<MembershipPlan>(
                      value: plan,
                      label: plan.name,
                      // The console puts the term and the price beside the
                      // name for the same reason: two plans in a catalogue
                      // routinely differ only by duration.
                      subtitle: <String>[
                        planTermLabel(plan),
                        formatMoney(plan.pricePaisa),
                        for (final SaleFee fee in _quoteFor(plan).rows)
                          if (fee.chargedPaisa > 0)
                            '+ ${formatMoney(fee.chargedPaisa)} ${fee.name.toLowerCase()}',
                      ].join(' · '),
                    ),
                ],
                onChanged: _choosePlan,
                validator: (MembershipPlan? v) =>
                    v == null ? 'Pick a plan, or turn the sale off.' : null,
              ),
      ),
      PlainDateField(
        label: 'Start date',
        helper: "Leave blank to start today at this gym's own date",
        emptyText: 'Today',
        value: _startDate,
        allowFuture: true,
        onPick: (DateTime? picked) => setState(() => _startDate = picked),
      ),
    ];
  }

  List<Widget> _paymentFields() {
    final bool takingMoney = _payment != PaymentStatus.unpaid;
    return <Widget>[
      TextFormField(
        controller: _discount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Discount',
          helperText: 'Optional. Taken off the price.',
          prefixText: 'NPR ',
        ),
        onChanged: _changeDiscount,
        validator: _moneyValidator,
      ),
      // Only once money is actually coming off. An empty reason sitting beside
      // an empty amount is a question nobody asked — and the RPC refuses a
      // reason without a discount just as firmly as the reverse.
      if (_discountAppliedPaisa > 0)
        PickerField<DiscountReason>(
          key: const ValueKey<String>('register-discount-reason'),
          label: 'Reason for the discount',
          sheetTitle: 'Why the discount?',
          hint: 'Pick a reason',
          value: _discountReason,
          options: <PickerOption<DiscountReason>>[
            for (final DiscountReason reason in DiscountReason.values)
              PickerOption<DiscountReason>(
                value: reason,
                label: discountReasonLabel(reason),
              ),
          ],
          onChanged: (DiscountReason? value) =>
              setState(() => _discountReason = value),
          validator: (DiscountReason? v) => v == null
              ? 'A discount the gym cannot explain later is one nobody can '
                    'question now.'
              : null,
        ),
      if (_discountAppliedPaisa > 0 && _discountReason == DiscountReason.other)
        TextFormField(
          controller: _discountNote,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'Describe the reason',
            helperText: 'Prints on the invoice',
          ),
          validator: (String? v) => (v?.trim().isEmpty ?? true)
              ? 'Describe the discount reason.'
              : null,
        ),
      PaymentStatusChoice(value: _payment, onChanged: _choosePayment),
      if (!takingMoney)
        // Nothing is sent, so nothing is recorded: the RPC raises the invoice
        // with the full amount outstanding, and it shows as due on the profile
        // and in the arrears report the moment the desk looks.
        const FormNote(
          'The invoice is raised in full and the whole amount shows as due. '
          'Record the payment from their profile when it comes in.',
        )
      else ...<Widget>[
        TextFormField(
          key: const ValueKey<String>('register-amount-paid'),
          controller: _amountPaid,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          // Paid in full means the price after the discount, and the field
          // follows the choice rather than the other way round — so a cashier
          // cannot leave a stale part-payment behind by switching back to
          // full.
          readOnly: _payment == PaymentStatus.full,
          decoration: InputDecoration(
            labelText: 'Paid now',
            prefixText: 'NPR ',
            helperText: _payment == PaymentStatus.full
                ? 'The full price after any discount'
                : 'What actually came in',
          ),
          onChanged: (_) => setState(() {}),
          validator: _moneyValidator,
        ),
        PickerField<PaymentMethod>(
          key: const ValueKey<String>('register-method'),
          label: 'Payment method',
          sheetTitle: 'How did it come in?',
          value: _method,
          options: <PickerOption<PaymentMethod>>[
            for (final PaymentMethod m in PaymentMethod.values)
              // `eSewa`, not `esewa`: the label the console prints on the
              // receipt, from `member_labels.dart`. The wire value was showing
              // through here.
              PickerOption<PaymentMethod>(
                value: m,
                label: paymentMethodLabel(m),
                icon: _methodIcon(m),
              ),
          ],
          onChanged: (PaymentMethod? v) =>
              setState(() => _method = v ?? PaymentMethod.cash),
        ),
        // Every digital rail issues a transaction id, and that id is the only
        // thing that reconciles this drawer against the wallet's statement —
        // so it is required once money has actually moved, and absent for
        // cash, where there is nothing to reconcile against.
        if (methodNeedsReference(_method) && _paidPaisa > 0)
          TextFormField(
            controller: _reference,
            decoration: InputDecoration(
              labelText: '${paymentMethodLabel(_method)} reference no.',
              helperText: 'The transaction id from the wallet or bank',
            ),
            validator: (String? v) => (v?.trim().isEmpty ?? true)
                ? 'A ${paymentMethodLabel(_method)} payment needs its '
                      'transaction reference.'
                : null,
          ),
      ],
    ];
  }

  /// An icon per rail, so the sheet is scannable at a counter rather than six
  /// lines of similar-length words.
  static IconData _methodIcon(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => Icons.payments_outlined,
    PaymentMethod.card => Icons.credit_card,
    PaymentMethod.bank => Icons.account_balance_outlined,
    PaymentMethod.esewa ||
    PaymentMethod.khalti ||
    PaymentMethod.fonepay => Icons.smartphone_outlined,
  };

  Future<void> _choosePhoto(RegisterPhotoChoice choice) async {
    final ImageSource? source = imageSourceFor(choice);
    if (source == null) {
      setState(() => _photoBytes = null);
      return;
    }

    final XFile? picked;
    try {
      picked = await (widget.picker ?? ImagePicker()).pickImage(
        source: source,
        // The same downscale as the profile's photo field: the bucket caps an
        // object at 5 MB and a phone camera clears that on its own.
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (error, stackTrace) {
      // A denied camera or library permission arrives here.
      if (mounted) showFailureSnackBar(context, mapError(error, stackTrace));
      return;
    }
    if (picked == null || !mounted) {
      return;
    }

    final Uint8List bytes;
    try {
      bytes = await picked.readAsBytes();
    } catch (error, stackTrace) {
      if (mounted) showFailureSnackBar(context, mapError(error, stackTrace));
      return;
    }
    if (!mounted) {
      return;
    }
    // Refused now, while the desk can still pick another, rather than after
    // the member is registered. Read off the bytes, so a HEIC is not passed
    // off as a JPEG.
    final String? type = photoContentTypeFor(bytes);
    if (type == null || !kAllowedPhotoTypes.contains(type)) {
      showFailureSnackBar(context, kUnsupportedPhotoFailure);
      return;
    }
    if (bytes.lengthInBytes > kMaxPhotoBytes) {
      showFailureSnackBar(
        context,
        const AppFailure(
          FailureKind.invalid,
          'That photo is over 5 MB. Take it again at a lower quality.',
        ),
      );
      return;
    }
    setState(() {
      _photoBytes = bytes;
      _photoType = type;
    });
  }

  /// Uploads the held photo for the member just registered. Null on success
  /// (or with no photo to upload), otherwise why it failed.
  Future<AppFailure?> _uploadPhoto(String memberId) async {
    final Uint8List? bytes = _photoBytes;
    final String? orgId = ref.read(claimsProvider)?.orgId;
    if (bytes == null) {
      return null;
    }
    if (orgId == null) {
      return const AppFailure(
        FailureKind.unknown,
        'This session has no gym to store the photo under.',
      );
    }
    setState(() => _uploadingPhoto = true);
    final MemberAdminOutcome outcome = await ref
        .read(memberAdminProvider.notifier)
        .setPhoto(
          memberId: memberId,
          orgId: orgId,
          bytes: bytes,
          contentType: _photoType,
        );
    if (mounted) setState(() => _uploadingPhoto = false);
    return switch (outcome) {
      MemberAdminSucceeded() => null,
      MemberAdminFailed(:final failure) => failure,
    };
  }

  /// Picking a plan prefills the amount with its full price, because paid in
  /// full at the desk is the common case and retyping the price the form
  /// already knows is how a cashier mistypes it.
  void _choosePlan(MembershipPlan? plan) {
    setState(() {
      _plan = plan;
      if (_payment == PaymentStatus.full) _fillFullAmount();
    });
  }

  void _changeDiscount(String _) {
    setState(() {
      if (_discountAppliedPaisa == 0) {
        // The RPC refuses a reason with no discount to explain, so clearing
        // the amount has to clear the reason with it.
        _discountReason = null;
        _discountNote.clear();
      }
      if (_payment == PaymentStatus.full) _fillFullAmount();
    });
  }

  /// The amount follows the choice: full refills it, unpaid empties it, and
  /// part leaves whatever is there for the cashier to correct — so switching
  /// back and forth never leaves a stale number behind.
  void _choosePayment(PaymentStatus next) {
    setState(() {
      _payment = next;
      switch (next) {
        case PaymentStatus.full:
          _fillFullAmount();
        case PaymentStatus.unpaid:
          _amountPaid.clear();
          _reference.clear();
        case PaymentStatus.part:
          break;
      }
    });
  }

  void _fillFullAmount() {
    final MembershipPlan? plan = _plan;
    _amountPaid.text = plan == null ? '' : fromPaisa(_totalPaisa);
  }

  String? _moneyValidator(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      final paisa = toPaisa(trimmed);
      return paisa < 0 ? 'That cannot be negative.' : null;
    } on FormatException {
      return 'Enter an amount in rupees.';
    }
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) {
      return;
    }

    // The sale's invariants are checked here, not only by the field
    // validators, for two independent reasons.
    //
    // The Plan picker carries the "pick a plan" validator, and it is replaced
    // by a note when no branch is chosen or the branch sells nothing — so the
    // form validates clean with the sale switched on, and registering only,
    // silently, is the one outcome that must not follow from that.
    //
    // And `Form.validate()` only reaches mounted fields. This form is a
    // ListView, which does not build what is off screen, so scrolling down to
    // Register can unmount the very field being validated. That is how a
    // discount with no reason got through in testing: refused by Postgres
    // (`check_violation`, `20260910130100_discount_reason_rpcs.sql`) and shown
    // to the desk as a failed registration rather than a missing answer.
    final bool sell = _sellPlan && _canSell;
    final AppFailure? saleGap = sell ? _saleGap() : null;
    if (saleGap != null) {
      showFailureSnackBar(context, saleGap);
      return;
    }

    final branchId = _branchId;
    if (branchId == null) {
      showFailureSnackBar(
        context,
        const AppFailure(
          FailureKind.unknown,
          'This session has no branch to register against. Sign out and back '
          'in, and tell whoever set up your account if it happens again.',
        ),
      );
      return;
    }

    final outcome = await ref
        .read(registerMemberProvider.notifier)
        .submit(
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
          homeBranchId: branchId,
          email: _blankToNull(_email.text),
          dateOfBirth: _dateOfBirth,
          gender: _gender,
          address: _blankToNull(_address.text),
          emergencyContactName: _blankToNull(_emergencyName.text),
          emergencyContactPhone: _blankToNull(_emergencyPhone.text),
          notes: _blankToNull(_notes.text),
          profession: _blankToNull(_profession.text),
          bloodGroup: _bloodGroup,
          // Every sale field is gated on the plan: the RPC refuses money or a
          // start date without one, so the UI must never send that shape.
          planId: sell ? _plan?.id : null,
          discountPaisa: sell ? _discountAppliedPaisa : 0,
          discountReason: sell && _discountAppliedPaisa > 0
              ? _discountReason
              : null,
          discountNote:
              sell &&
                  _discountAppliedPaisa > 0 &&
                  _discountReason == DiscountReason.other
              ? _blankToNull(_discountNote.text)
              : null,
          amountPaidPaisa: sell ? _paidPaisa : 0,
          method: _method,
          referenceNo: sell && _payment != PaymentStatus.unpaid
              ? _blankToNull(_reference.text)
              : null,
          startDate: sell ? _startDate : null,
          visitorId: widget.visitorId,
        );

    if (!mounted) {
      return;
    }

    switch (outcome) {
      case RegisterSucceeded(:final result, :final linkFailure):
        // The member exists now, so the photo has an id to live under. Held
        // before the upload: the retry below has to outlive this screen.
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        final ColorScheme colors = Theme.of(context).colorScheme;
        final ProviderContainer container = ProviderScope.containerOf(
          context,
          listen: false,
        );
        final Uint8List? photo = _photoBytes;
        final String photoType = _photoType;
        final AppFailure? photoFailure = await _uploadPhoto(result.memberId);
        if (!mounted) {
          return;
        }
        if (linkFailure != null) {
          // Say which half happened. "Registration failed" would be a lie and
          // would send the desk to register them a second time.
          showFailureSnackBar(
            context,
            AppFailure(
              linkFailure.kind,
              '${result.memberCode} was registered, but the walk-in could not '
              'be marked as joined: ${linkFailure.message}',
              cause: linkFailure.cause,
              code: linkFailure.code,
            ),
          );
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  result.sold
                      ? 'Registered ${result.memberCode}, '
                            '${formatMoney(result.duePaisa ?? 0)} outstanding'
                      : 'Registered ${result.memberCode}',
                ),
              ),
            );
        }
        if (photoFailure != null && photo != null) {
          // The registration stands either way. Saying so first stops the
          // desk registering them a second time to get the photo on.
          _offerPhotoRetry(
            messenger: messenger,
            colors: colors,
            container: container,
            memberId: result.memberId,
            memberCode: result.memberCode,
            orgId: ref.read(claimsProvider)?.orgId,
            bytes: photo,
            contentType: photoType,
            failure: photoFailure,
          );
        }
        Navigator.of(context).pop(result.memberId);
      case RegisterFailed(:final failure):
        // Nothing was saved, and the form keeps everything typed.
        showFailureSnackBar(context, failure);
    }
  }

  /// Shows a photo upload failure with a Retry that still works once this
  /// screen has been popped: it holds the app's [ProviderContainer] and the
  /// root [ScaffoldMessengerState], not this screen's context.
  static void _offerPhotoRetry({
    required ScaffoldMessengerState messenger,
    required ColorScheme colors,
    required ProviderContainer container,
    required String memberId,
    required String memberCode,
    required String? orgId,
    required Uint8List bytes,
    required String contentType,
    required AppFailure failure,
  }) {
    Future<void> retry() async {
      if (orgId == null) {
        return;
      }
      final MemberAdminOutcome outcome = await container
          .read(memberAdminProvider.notifier)
          .setPhoto(
            memberId: memberId,
            orgId: orgId,
            bytes: bytes,
            contentType: contentType,
          );
      if (!messenger.mounted) {
        return;
      }
      switch (outcome) {
        case MemberAdminSucceeded():
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('Photo saved for $memberCode')),
            );
        case MemberAdminFailed(failure: final again):
          _offerPhotoRetry(
            messenger: messenger,
            colors: colors,
            container: container,
            memberId: memberId,
            memberCode: memberCode,
            orgId: orgId,
            bytes: bytes,
            contentType: contentType,
            failure: again,
          );
      }
    }

    messenger.showSnackBar(
      failureSnackBar(
        colors,
        AppFailure(
          failure.kind,
          '$memberCode was registered, but the photo did not upload: '
          '${failure.message}',
          cause: failure.cause,
          code: failure.code,
        ),
        // A refusal repeats itself, so it gets no Retry (failure_snackbar.dart).
        onRetry: failure.isRefusal || orgId == null ? null : retry,
        duration: const Duration(seconds: 10),
      ),
    );
  }

  /// What is missing from the sale, in the words the desk needs. Null when it
  /// is complete.
  AppFailure? _saleGap() {
    if (_plan == null) {
      return const AppFailure(
        FailureKind.invalid,
        'Pick a plan, or turn the sale off and register only.',
      );
    }
    if (_discountAppliedPaisa > 0 && _discountReason == null) {
      return const AppFailure(
        FailureKind.invalid,
        'Choose a reason for the discount.',
      );
    }
    if (_discountAppliedPaisa > 0 &&
        _discountReason == DiscountReason.other &&
        _discountNote.text.trim().isEmpty) {
      return const AppFailure(
        FailureKind.invalid,
        'Describe the discount reason.',
      );
    }
    if (_payment != PaymentStatus.unpaid &&
        methodNeedsReference(_method) &&
        _paidPaisa > 0 &&
        _reference.text.trim().isEmpty) {
      return AppFailure(
        FailureKind.invalid,
        'A ${paymentMethodLabel(_method)} payment needs its transaction '
        'reference.',
      );
    }
    return null;
  }

  static String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
