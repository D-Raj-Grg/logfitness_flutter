// Profession and blood group: two optional member details, plain text columns
// on `public.members` with check constraints rather than Postgres enums. See
// `logfitness_saas/supabase/migrations/20261218150100_split_payment_methods.sql`
// (`members_profession_shape`, `members_blood_group_known`).

/// `members_blood_group_known`, in the order a form lists them.
const List<String> kBloodGroups = <String>[
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

/// `members_profession_shape`: 1 to 80 characters, trimmed.
const int kProfessionMaxLength = 80;

/// The field error for a typed profession, or null when it may be saved.
/// Blank is fine: the column is optional and blank is sent as null.
String? professionError(String? value) {
  final String typed = value?.trim() ?? '';
  if (typed.length > kProfessionMaxLength) {
    return 'Keep it under $kProfessionMaxLength characters.';
  }
  return null;
}
