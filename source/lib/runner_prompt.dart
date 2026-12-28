import 'gecko_controller.dart';

/// R6872. The flag is receiver+0x43 at construction time.
/// The exact original class and rendering are unresolved.
class RunnerStopPrompt {
  final bool flag43;
  const RunnerStopPrompt(this.flag43);
  static const title = 'Stop the booking?';
  static const actions = ['Keep going', 'Stop'];
  String get message => flag43
      ? 'The payment has started. If you stop now, check IRCTC → My Transactions for the ticket.'
      : 'The agent stops and the page stays open.';
  // R6874 and R6873 pass these to R6759. Their own return is null.
  void press(int index, void Function(bool) complete) {
    RangeError.checkValidIndex(index, actions);
    complete(index == 1);
  }
}

/// R6875/R6878. Keep null on absent session and delegate fallback before
/// checking the raw client's disposed bit. This is an offline review adapter.
class RunnerBrowserControls {
  final GeckoBrowserSession? session;
  const RunnerBrowserControls(this.session);
  Future<void>? reload() => session?.reload();
  Future<void>? goBack() => session?.goBack();
}
