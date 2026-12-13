import 'place_model.dart';

/// A saved address entry with the richer detail the Address Book module
/// needs beyond a plain [PlaceModel] (2.3 Address Book): custom labels,
/// apartment/building details, gate instructions, delivery notes.
class AddressEntry {
  final String id;
  final PlaceModel place;
  final String customLabel;
  final String? buildingDetails;
  final String? gateInstructions;
  final String? deliveryNotes;

  const AddressEntry({
    required this.id,
    required this.place,
    required this.customLabel,
    this.buildingDetails,
    this.gateInstructions,
    this.deliveryNotes,
  });

  AddressEntry copyWith({
    PlaceModel? place,
    String? customLabel,
    String? buildingDetails,
    String? gateInstructions,
    String? deliveryNotes,
  }) {
    return AddressEntry(
      id: id,
      place: place ?? this.place,
      customLabel: customLabel ?? this.customLabel,
      buildingDetails: buildingDetails ?? this.buildingDetails,
      gateInstructions: gateInstructions ?? this.gateInstructions,
      deliveryNotes: deliveryNotes ?? this.deliveryNotes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'place': place.toJson(),
        'customLabel': customLabel,
        'buildingDetails': buildingDetails,
        'gateInstructions': gateInstructions,
        'deliveryNotes': deliveryNotes,
      };

  factory AddressEntry.fromJson(Map<String, dynamic> json) {
    return AddressEntry(
      id: json['id'] as String,
      place: PlaceModel.fromJson(json['place'] as Map<String, dynamic>),
      customLabel: json['customLabel'] as String,
      buildingDetails: json['buildingDetails'] as String?,
      gateInstructions: json['gateInstructions'] as String?,
      deliveryNotes: json['deliveryNotes'] as String?,
    );
  }
}
