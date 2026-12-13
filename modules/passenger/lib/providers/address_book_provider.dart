import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/local_store.dart';
import '../models/address_entry_model.dart';
import '../models/place_model.dart';

const _addressBookKey = 'address_book_entries';

List<AddressEntry> _seedEntries() => const [
      AddressEntry(
        id: 'addr_home',
        customLabel: 'Home',
        buildingDetails: 'Cluster B, House No. 12',
        gateInstructions: 'Blue gate, code #4471',
        place: PlaceModel(
          id: 'home',
          title: 'Home',
          subtitle: 'Jl. Dago Pojok No. 12, Bandung',
          lat: -6.8915,
          lng: 107.6107,
          label: PlaceLabel.home,
        ),
      ),
      AddressEntry(
        id: 'addr_work',
        customLabel: 'Work',
        buildingDetails: 'Floor 14, Suite B',
        gateInstructions: 'Use east lobby entrance',
        place: PlaceModel(
          id: 'work',
          title: 'Work',
          subtitle: 'Menara BRI, Jl. Asia Afrika, Bandung',
          lat: -6.9214,
          lng: 107.6083,
          label: PlaceLabel.work,
        ),
      ),
      AddressEntry(
        id: 'addr_fav1',
        customLabel: "Mom's House",
        deliveryNotes: 'Leave packages with the security guard',
        place: PlaceModel(
          id: 'fav_mom',
          title: "Mom's House",
          subtitle: 'Jl. Riau No. 45, Bandung',
          lat: -6.9024,
          lng: 107.6186,
          label: PlaceLabel.favorite,
        ),
      ),
    ];

/// Manages the passenger's saved address book (2.3), persisted locally so
/// added/edited/deleted entries survive an app restart.
class AddressBookNotifier extends StateNotifier<List<AddressEntry>> {
  AddressBookNotifier() : super(_seedEntries()) {
    _restore();
  }

  Future<void> _restore() async {
    final saved = await LocalStore.getJson(_addressBookKey);
    if (saved == null) return;
    try {
      final list = (saved['entries'] as List)
          .map((e) => AddressEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      state = list;
    } catch (_) {
      // Corrupt/old-shape data — keep the seed entries rather than crash.
    }
  }

  void _persist() {
    LocalStore.setJson(_addressBookKey, {'entries': state.map((e) => e.toJson()).toList()});
  }

  void addEntry(AddressEntry entry) {
    state = [...state, entry];
    _persist();
  }

  void updateEntry(String id, AddressEntry Function(AddressEntry) update) {
    state = [
      for (final e in state)
        if (e.id == id) update(e) else e,
    ];
    _persist();
  }

  void removeEntry(String id) {
    state = state.where((e) => e.id != id).toList();
    _persist();
  }
}

final addressBookProvider = StateNotifierProvider<AddressBookNotifier, List<AddressEntry>>((ref) {
  return AddressBookNotifier();
});
