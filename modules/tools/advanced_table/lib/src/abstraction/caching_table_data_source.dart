import 'dart:convert';

import '../models/sort_filter.dart';
import 'table_data_source.dart';

class _CacheEntry {
  final TableDataPage page;
  final DateTime storedAt;
  _CacheEntry(this.page, this.storedAt);
}

/// Wraps another [TableDataSource] with an in-memory LRU cache keyed by
/// the exact (sorts, filters, page, pageSize) combination requested.
///
/// This is what makes paging *back* to a page you've already seen, or
/// re-applying a filter/sort combination you've already used this
/// session, free instead of re-hitting the network — genuinely useful
/// for a remote-backed [TableDataSource] over "large data"; pointless
/// (but harmless) to wrap around an already-synchronous
/// [InMemoryTableDataSource].
///
/// **The cache has no idea what your data means.** If a row can be
/// edited or another client can change server-side data, cached pages
/// can go stale. Call [invalidateAll] after any mutation you know
/// should invalidate previously-fetched pages (e.g. right before calling
/// `controller.reload()` in an `onCellEdit` handler).
class CachingTableDataSource implements TableDataSource {
  final TableDataSource inner;

  /// Maximum number of distinct (sort/filter/page) combinations to keep
  /// cached. Oldest-accessed entries are evicted first once exceeded.
  final int maxEntries;

  /// How long a cached entry stays valid. Null means entries never expire
  /// on their own (only eviction by [maxEntries] or [invalidateAll]
  /// removes them) — reasonable for data that only changes through this
  /// app's own edits, which you'd invalidate explicitly anyway.
  final Duration? ttl;

  // A plain Map preserves insertion order (LinkedHashMap semantics), and
  // removing+reinserting a key on access moves it to the "most recently
  // used" end — that's the whole LRU implementation, no extra data
  // structure needed.
  final Map<String, _CacheEntry> _cache = {};

  // Tracks requests currently in flight, keyed the same way as _cache.
  // Without this, two near-simultaneous requests for the same
  // (sort/filter/page) combination — e.g. a double-tap on "next", or two
  // widgets independently reading the same page — would each fire their
  // own call to `inner.load`. With it, the second caller just awaits the
  // first's in-progress Future instead.
  final Map<String, Future<TableDataPage>> _inFlight = {};

  CachingTableDataSource(this.inner, {this.maxEntries = 50, this.ttl});

  @override
  Future<TableDataPage> load({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  }) {
    final key = _keyFor(sorts, filters, page, pageSize, globalSearch);

    final cached = _cache[key];
    if (cached != null) {
      final expired = ttl != null && DateTime.now().difference(cached.storedAt) > ttl!;
      if (!expired) {
        _cache.remove(key);
        _cache[key] = cached; // reinsert -> marks as most-recently-used
        return Future.value(cached.page);
      }
      _cache.remove(key);
    }

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = inner
        .load(sorts: sorts, filters: filters, page: page, pageSize: pageSize, globalSearch: globalSearch)
        .then((result) {
      _cache[key] = _CacheEntry(result, DateTime.now());
      if (_cache.length > maxEntries) {
        _cache.remove(_cache.keys.first); // least-recently-used
      }
      return result;
    }).whenComplete(() => _inFlight.remove(key));

    _inFlight[key] = future;
    return future;
  }

  /// Drops every cached page, forcing the next [load] for any
  /// combination to hit [inner] again. Call this after a mutation that
  /// could make previously-cached pages stale.
  void invalidateAll() => _cache.clear();

  /// Drops cached pages for one specific (sorts, filters, page, pageSize,
  /// globalSearch) combination, if you know precisely which one is now
  /// stale and don't want to pay for refetching everything else.
  void invalidate({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  }) =>
      _cache.remove(_keyFor(sorts, filters, page, pageSize, globalSearch));

  String _keyFor(
    List<SortSpec> sorts,
    List<FilterSpec> filters,
    int page,
    int pageSize,
    String? globalSearch,
  ) {
    return jsonEncode({
      'sorts': [for (final s in sorts) '${s.columnKey}:${s.direction.name}'],
      'filters': [for (final f in filters) '${f.columnKey}:${f.value}'],
      'page': page,
      'pageSize': pageSize,
      'globalSearch': globalSearch ?? '',
    });
  }
}
