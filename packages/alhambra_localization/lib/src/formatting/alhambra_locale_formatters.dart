import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../locale/locale_tag.dart';

/// Locale-aware display formatting helpers.
///
/// These helpers format values only. They do not convert currencies, change
/// timezones, or apply business rounding policies.
class AlhambraLocaleFormatters {
  const AlhambraLocaleFormatters._();

  static NumberFormat decimal(
    Locale locale, {
    int? decimalDigits,
  }) {
    return NumberFormat.decimalPatternDigits(
      locale: LocaleTag.fromLocale(locale).intlLocale,
      decimalDigits: decimalDigits,
    );
  }

  static NumberFormat currency(
    Locale locale, {
    required String currencyCode,
    int? decimalDigits,
    bool name = false,
  }) {
    return NumberFormat.currency(
      locale: LocaleTag.fromLocale(locale).intlLocale,
      name: name ? currencyCode : null,
      symbol: name ? '' : currencyCode,
      decimalDigits: decimalDigits,
    );
  }

  static NumberFormat percent(
    Locale locale, {
    int? decimalDigits,
  }) {
    return NumberFormat.percentPattern(
      LocaleTag.fromLocale(locale).intlLocale,
    )..maximumFractionDigits = decimalDigits ?? 0;
  }

  static DateFormat date(
    Locale locale, {
    String? pattern,
  }) {
    final name = LocaleTag.fromLocale(locale).intlLocale;
    return pattern == null ? DateFormat.yMMMd(name) : DateFormat(pattern, name);
  }

  static DateFormat time(
    Locale locale, {
    String? pattern,
  }) {
    final name = LocaleTag.fromLocale(locale).intlLocale;
    return pattern == null ? DateFormat.jm(name) : DateFormat(pattern, name);
  }

  static DateFormat dateTime(
    Locale locale, {
    String? pattern,
  }) {
    final name = LocaleTag.fromLocale(locale).intlLocale;
    return pattern == null
        ? DateFormat.yMMMd(name).add_jm()
        : DateFormat(pattern, name);
  }
}
