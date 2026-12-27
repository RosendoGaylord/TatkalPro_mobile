// Strictly SYNTHETIC test fixtures for automated widget/integration tests.
// Never substituted as runtime application data.
import 'package:tatkalpro_recovery/data/catalog_loader.dart';
import 'package:tatkalpro_recovery/screens/station_picker_screen.dart';

const List<StationEntry> syntheticTestStations = <StationEntry>[
  StationEntry(code: 'NDLS', name: 'New Delhi (synthetic fixture)'),
  StationEntry(code: 'BCT', name: 'Mumbai Central (synthetic fixture)'),
  StationEntry(code: 'SBC', name: 'KSR Bengaluru (synthetic fixture)'),
];

const List<TrainEntry> syntheticTestTrains = <TrainEntry>[
  TrainEntry(number: '12952', name: 'Synthetic Express A'),
  TrainEntry(number: '12627', name: 'Synthetic Express B'),
];
