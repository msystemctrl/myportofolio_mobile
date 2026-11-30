import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

/// Portfolio experience synchronized with the Django REST Framework API.
///
/// Field yang dihitung server (id, started_at, category_display, is_ongoing,
/// appreciation_count) tidak ikut dikirim pada body POST.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    this.categoryDisplay = '',
    this.thumbnail = '',
    this.startedAt = '',
    this.endedAt,
    this.isOngoing = false,
    this.appreciationCount = 0,
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String description;

  /// Kunci kategori, misalnya `organization` atau `competition`.
  final String category;

  @JsonKey(includeToJson: false)
  final String categoryDisplay;

  /// Opsional: URL gambar, boleh kosong.
  final String thumbnail;

  @JsonKey(includeToJson: false)
  final String startedAt;

  /// Opsional: null berarti pengalaman masih berlangsung.
  final String? endedAt;

  @JsonKey(includeToJson: false)
  final bool isOngoing;

  @JsonKey(includeToJson: false)
  final int appreciationCount;

  /// Tanggal mulai tanpa bagian jam, contoh `2025-06-01`.
  String get startedDate => _dateOnly(startedAt);

  /// Tanggal selesai tanpa bagian jam, atau null bila masih berlangsung.
  String? get endedDate => endedAt == null ? null : _dateOnly(endedAt!);

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);

  static String _dateOnly(String value) =>
      value.length >= 10 ? value.substring(0, 10) : value;
}
