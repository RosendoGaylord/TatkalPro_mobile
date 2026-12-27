// P12 B5. Offline state writes relative to the captured tagged receiver.
// These offsets do not identify a business state or a single receiver class.
class RunnerSlots {
  final Map<int, Object?> slots;
  RunnerSlots(this.slots);
  Object? apply(int region, {int? captured}) {
    switch (region) {
      case 6258:
        return slots[0xb3] = null;
      case 6924:
        return slots[0x73] = true;
      case 6927:
        return slots[0x6f] = null;
      case 6948:
        return slots[0x73] = false;
      case 6959:
        return slots[0xb7] = true;
      case 6967:
        return slots[0xb7] = false;
      case 8885:
        return slots[0x1b] = false;
      case 9224:
        return slots[0x1b] = true;
      case 9299:
        return slots[0xa7] = false;
      case 6803:
        final value = captured!;
        if (value < -1073741824 || value > 1073741823)
          throw RangeError.value(value);
        slots[0x5f] = value;
        return value;
      case 6885:
        slots[0x8b] = null;
        slots[0x5f] = -1;
        return null;
      case 9292:
        slots[0x33] = (slots[0x33] as int) + 1;
        slots[0x23] = '';
        slots[0x9f] = '';
        return null;
      case 14712:
        return null;
      default:
        throw UnsupportedError('Unmapped R$region');
    }
  }
}
