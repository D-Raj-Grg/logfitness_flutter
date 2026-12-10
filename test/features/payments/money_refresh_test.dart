// A recorded payment has to move the totals on the screens still mounted.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/payments/payment_rpc_results.dart';
import 'package:logfitness_flutter/data/payments/payments_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/payments/payment_queries.dart';
import 'package:logfitness_flutter/features/payments/record_payment_controller.dart';

class _Repo implements PaymentsRepository {
  int arrearsReads = 0;
  bool fail = false;

  @override
  Future<List<ArrearsRow>> arrearsReport({List<String>? branchIds}) async {
    arrearsReads++;
    return <ArrearsRow>[];
  }

  @override
  Future<RecordPaymentResult> recordPayment({
    required String invoiceId,
    required int amountPaisa,
    PaymentMethod method = PaymentMethod.cash,
    String? referenceNo,
    String? notes,
  }) async {
    if (fail) throw StateError('refused');
    return RecordPaymentResult(
      paymentId: 'pay-1',
      invoiceId: invoiceId,
      paidPaisa: amountPaisa,
      duePaisa: 0,
      status: InvoiceStatus.paid,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  test(
    'a mounted total is re-read after a payment, not after a failure',
    () async {
      final _Repo repo = _Repo();
      final ProviderContainer container = ProviderContainer(
        overrides: [paymentsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final arrears = arrearsProvider(const ArrearsQuery());
      container.listen(arrears, (_, _) {});
      container.listen(recordPaymentProvider, (_, _) {});
      await container.read(arrears.future);

      Future<void> pay() async {
        await container
            .read(recordPaymentProvider.notifier)
            .submit(invoiceId: 'inv-1', amountPaisa: 100);
        await container.read(arrears.future);
      }

      repo.fail = true;
      await pay();
      expect(repo.arrearsReads, 1);

      repo.fail = false;
      await pay();
      expect(repo.arrearsReads, 2);
    },
  );
}
