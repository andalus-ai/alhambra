import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/address_entry_model.dart';
import '../models/place_model.dart';
import '../providers/address_book_provider.dart';
import '../widgets/address/address_entry_card.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/empty_state.dart';

/// 2.3 Address Book
/// Home, work, favorites, recent destinations, custom labels,
/// apartment/building details, gate instructions, delivery notes.
class AddressBookScreen extends ConsumerWidget {
  const AddressBookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(addressBookProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Address Book'),
        actions: [
          IconButton(onPressed: () => _showAddressForm(context, ref), icon: const Icon(Icons.add_rounded)),
        ],
      ),
      body: entries.isEmpty
          ? EmptyState(
              icon: Icons.book_rounded,
              title: 'No saved addresses yet',
              subtitle: 'Add your home, work, or favorite places for faster booking',
              action: AppPrimaryButton(label: 'Add address', onPressed: () => _showAddressForm(context, ref)),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                for (final entry in entries)
                  AddressEntryCard(
                    entry: entry,
                    onEdit: () => _showAddressForm(context, ref, existing: entry),
                    onDelete: () => ref.read(addressBookProvider.notifier).removeEntry(entry.id),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddressForm(context, ref),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Add address'),
      ),
    );
  }

  void _showAddressForm(BuildContext context, WidgetRef ref, {AddressEntry? existing}) {
    final labelController = TextEditingController(text: existing?.customLabel ?? '');
    final addressController = TextEditingController(text: existing?.place.subtitle ?? '');
    final buildingController = TextEditingController(text: existing?.buildingDetails ?? '');
    final gateController = TextEditingController(text: existing?.gateInstructions ?? '');
    final notesController = TextEditingController(text: existing?.deliveryNotes ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(existing != null ? 'Edit address' : 'Add new address', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 16),
              _formField('Label', 'e.g. Grandma\'s house', labelController),
              const SizedBox(height: 12),
              _formField('Address', 'Street, building, city', addressController),
              const SizedBox(height: 12),
              _formField('Building details (optional)', 'Floor, unit, cluster', buildingController),
              const SizedBox(height: 12),
              _formField('Gate instructions (optional)', 'Gate code, entrance notes', gateController),
              const SizedBox(height: 12),
              _formField('Delivery notes (optional)', 'Notes shared with drivers', notesController),
              const SizedBox(height: 18),
              AppPrimaryButton(
                label: existing != null ? 'Save changes' : 'Save address',
                onPressed: () {
                  final notifier = ref.read(addressBookProvider.notifier);
                  if (existing != null) {
                    notifier.updateEntry(
                      existing.id,
                      (e) => e.copyWith(
                        customLabel: labelController.text.trim(),
                        place: e.place.copyWith(subtitle: addressController.text.trim()),
                        buildingDetails: buildingController.text.trim().isEmpty ? null : buildingController.text.trim(),
                        gateInstructions: gateController.text.trim().isEmpty ? null : gateController.text.trim(),
                        deliveryNotes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                      ),
                    );
                  } else {
                    final id = 'addr_${DateTime.now().millisecondsSinceEpoch}';
                    notifier.addEntry(AddressEntry(
                      id: id,
                      customLabel: labelController.text.trim().isEmpty ? 'New address' : labelController.text.trim(),
                      buildingDetails: buildingController.text.trim().isEmpty ? null : buildingController.text.trim(),
                      gateInstructions: gateController.text.trim().isEmpty ? null : gateController.text.trim(),
                      deliveryNotes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                      place: PlaceModel(
                        id: id,
                        title: labelController.text.trim().isEmpty ? 'New address' : labelController.text.trim(),
                        subtitle: addressController.text.trim(),
                        lat: -6.9,
                        lng: 107.6,
                        label: PlaceLabel.favorite,
                      ),
                    ));
                  }
                  Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formField(String label, String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(controller: controller, decoration: InputDecoration(hintText: hint)),
      ],
    );
  }
}
