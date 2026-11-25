// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'project.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Project _$ProjectFromJson(Map<String, dynamic> json) => Project(
  id: json['id'] as String?,
  title: json['title'] as String,
  meta: json['meta'] as String,
  description: json['description'] as String,
  tags: json['tags'] as String,
  order: (json['order'] as num?)?.toInt() ?? 0,
  projectUrl: json['project_url'] as String? ?? '',
  projectImageUrl: json['project_image_url'] as String? ?? '',
);

Map<String, dynamic> _$ProjectToJson(Project instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'meta': instance.meta,
  'description': instance.description,
  'tags': instance.tags,
  'order': instance.order,
  'project_url': instance.projectUrl,
  'project_image_url': instance.projectImageUrl,
};
