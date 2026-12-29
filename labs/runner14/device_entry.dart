import 'main.dart' show launchRecovery;
import 'device_runner.dart' show RunnerLab;

Future<void> main() => launchRecovery(agent: (_) => const RunnerLab());
