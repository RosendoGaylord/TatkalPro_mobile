// R6235 after the unawaited R16581 call. Only synthetic history inputs.
// Keep completion separate from R6232, where failures may only be notices.
import 'runner_results.dart';

class RunnerCompletion {
  RunnerCompletion(this.results);
  final RunnerResults results;
  final effects = <Object>[];
  String? status, pnr;
  Future<void>? frameReply;
  void apply(
    HistoryIntent? entry, {
    required bool timer,
    required bool lazy,
    Future<void> Function()? resetFrames,
  }) {
    if (entry == null) return;
    final runner = results.runner;
    final message = switch (entry.status) {
      'SUCCESS' => '✅ BOOKING COMPLETE! PNR: ${entry.pnr}',
      'CANCELLED' => '⚠️ Booking cancelled — saved to My Bookings',
      'PAYMENT_FAILED' => '❌ Payment failed — saved to My Bookings',
      'TIMEOUT' => '⏱ No PNR seen — saved to My Bookings',
      'PAYMENT_PENDING' => '⏳ Paid in the UPI app but IRCTC did not confirm. Check IRCTC › My Transactions. If no ticket, IRCTC refunds the money to your account automatically.',
      _ => 'Booking ended (${entry.status}) — saved to My Bookings',
    };
    effects.add(['message', message]);
    if (entry.status == 'SUCCESS') {
      runner.stage = 6;
      effects.add('R16580');
    }
    if (timer) effects.add('cleanup');
    if (resetFrames != null) {
      effects.add('frameMode');
      frameReply = resetFrames();
    }
    // PP[14969] -> R6257. This commits before any frameMode reply.
    runner.active = false;
    pnr = entry.pnr;
    status = entry.status;
    results.paymentNotice = null;
    if (lazy) effects.add('init');
    effects.add('R588');
  }
}
