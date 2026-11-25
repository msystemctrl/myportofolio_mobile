import 'package:json_annotation/json_annotation.dart';

part 'project.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Project {
  final String? id;
  final String title;
  final String meta;
  final String description;
  final String tags;
  final int order;
  final String projectUrl;
  final String projectImageUrl;

  Project({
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

  Map<String, dynamic> toJson() => _$ProjectToJson(this);
}
