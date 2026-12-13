/// Represents any point of interest: current location, search result,
/// saved address (home/work), or a trip stop.
class PlaceModel {
  final String id;
  final String title;
  final String subtitle;
  final double lat;
  final double lng;
  final PlaceLabel label;

  const PlaceModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
    this.label = PlaceLabel.recent,
  });

  PlaceModel copyWith({String? title, String? subtitle, PlaceLabel? label}) {
    return PlaceModel(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      lat: lat,
      lng: lng,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'lat': lat,
        'lng': lng,
        'label': label.name,
      };

  factory PlaceModel.fromJson(Map<String, dynamic> json) {
    return PlaceModel(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      label: PlaceLabel.values.firstWhere((l) => l.name == json['label'], orElse: () => PlaceLabel.recent),
    );
  }
}

enum PlaceLabel { home, work, favorite, recent, current, searchResult }

extension PlaceLabelX on PlaceLabel {
  String get displayName {
    switch (this) {
      case PlaceLabel.home:
        return 'Home';
      case PlaceLabel.work:
        return 'Work';
      case PlaceLabel.favorite:
        return 'Favorite';
      case PlaceLabel.recent:
        return 'Recent';
      case PlaceLabel.current:
        return 'Current location';
      case PlaceLabel.searchResult:
        return 'Search result';
    }
  }
}
