import 'package:json_annotation/json_annotation.dart';

part 'project.g.dart';

/// Portfolio project synchronized with the Django REST Framework API.
///
/// Nama field Dart (camelCase) dipetakan otomatis ke kunci JSON snake_case
/// milik DRF, misalnya `projectUrl` <-> `project_url`.
@JsonSerializable(fieldRename: FieldRename.snake)
class Project {
  const Project({
    this.id,
    required this.title,
    required this.meta,
    required this.description,
    required this.tags,
    this.order = 0,
    this.projectUrl = '',
    this.projectImageUrl = '',
  });

  factory Project.fromJson(Map<String, dynamic> json) =>
      _$ProjectFromJson(json);

  /// UUID ditetapkan oleh server, sehingga tidak ikut dikirim pada body POST.
  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String meta;
  final String description;
  final String tags;

  /// Field opsional: nilai default pada constructor dipakai generator saat
  /// kunci JSON tidak ada atau bernilai null.
  final int order;
  final String projectUrl;
  final String projectImageUrl;

  Map<String, dynamic> toJson() => _$ProjectToJson(this);
}
