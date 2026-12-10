// "Send a test through the SIM": the number and the words.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_validation.dart';

typedef SmsTest = ({String to, String body});

const String kSmsTestDefaultBody = 'Test from Lord of Gyms SIM';

/// Null when closed without sending.
Future<SmsTest?> showSmsTestDialog(BuildContext context) => showDialog<SmsTest>(
  context: context,
  builder: (BuildContext context) => const _SmsTestDialog(),
);

class _SmsTestDialog extends StatefulWidget {
  const _SmsTestDialog();

  @override
  State<_SmsTestDialog> createState() => _SmsTestDialogState();
}

class _SmsTestDialogState extends State<_SmsTestDialog> {
  final TextEditingController _to = TextEditingController();
  final TextEditingController _body = TextEditingController(
    text: kSmsTestDefaultBody,
  );
  String? _toError;
  String? _bodyError;

  @override
  void dispose() {
    _to.dispose();
    _body.dispose();
    super.dispose();
  }

  void _send() {
    final String? toError = validateTestNumber(_to.text);
    final String? bodyError = validateTestBody(_body.text);
    if (toError != null || bodyError != null) {
      setState(() {
        _toError = toError;
        _bodyError = bodyError;
      });
      return;
    }
    Navigator.of(context).pop((to: _to.text.trim(), body: _body.text.trim()));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Send a test through the SIM'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Goes out from the SIM in the device, not the gateway. It costs '
          'whatever the SIM pack charges for one SMS.',
        ),
        const SizedBox(height: Brand.spaceMd),
        TextField(
          key: const ValueKey<String>('sms-test-to'),
          controller: _to,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Mobile number',
            hintText: '98XXXXXXXX',
            errorText: _toError,
          ),
          onChanged: (_) => setState(() => _toError = null),
        ),
        const SizedBox(height: Brand.spaceSm),
        TextField(
          key: const ValueKey<String>('sms-test-body'),
          controller: _body,
          minLines: 2,
          maxLines: 4,
          maxLength: 320,
          decoration: InputDecoration(
            labelText: 'Message',
            errorText: _bodyError,
          ),
          onChanged: (_) => setState(() => _bodyError = null),
        ),
      ],
    ),
    actions: <Widget>[
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _to.text.trim().isEmpty || _body.text.trim().isEmpty
            ? null
            : _send,
        child: const Text('Send test'),
      ),
    ],
  );
}
