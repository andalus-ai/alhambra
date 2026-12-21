/// Instrument category accepted by a payment host.
enum PaymentInstrumentType {
  card,
  bankAccount,
  bankTransfer,
  qr,
  wallet,
  cash,
  corporateAccount,
  other,
}

/// Safe, display-oriented metadata for a tokenized or externally managed
/// payment instrument.
///
/// [providerReference] is an opaque reference understood by a trusted host
/// adapter. It must never contain a PAN, CVV, bank credential or provider
/// secret. The core package does not tokenize or authorize instruments.
final class PaymentInstrument {
  const PaymentInstrument({
    required this.id,
    required this.type,
    required this.displayName,
    required this.provider,
    required this.providerReference,
    this.brand,
    this.lastFour,
    this.isDefault = false,
    this.isReusable = true,
  })  : assert(id != ''),
        assert(displayName != ''),
        assert(provider != ''),
        assert(providerReference != ''),
        assert(lastFour == null || lastFour.length == 4);

  final String id;
  final PaymentInstrumentType type;
  final String displayName;
  final String provider;
  final String providerReference;
  final String? brand;
  final String? lastFour;
  final bool isDefault;
  final bool isReusable;
}
