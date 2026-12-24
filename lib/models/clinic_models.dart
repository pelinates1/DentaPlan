import 'package:equatable/equatable.dart';

class Clinic extends Equatable {
  const Clinic({
    required this.id,
    required this.name,
    required this.city,
    this.district = '',
    this.address = '',
    this.phone = '',
    this.workingHours = 'Pzt-Cmt 09:00 - 18:00',
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String city;
  final String district;
  final String address;
  final String phone;
  final String workingHours;
  final double ratingAvg;
  final int ratingCount;
  final bool isActive;

  factory Clinic.fromJson(Map<String, dynamic> json) {
    return Clinic(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      city: json['city'] as String? ?? '',
      district: json['district'] as String? ?? '',
      address: json['address'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      workingHours: json['working_hours'] as String? ?? '',
      ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        city,
        district,
        phone,
        ratingAvg,
        ratingCount,
        isActive,
      ];
}

class TreatmentCategory extends Equatable {
  const TreatmentCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.iconName = 'medical_services',
    this.colorHex = '#0EA5E9',
    this.isActive = true,
  });

  final String id;
  final String name;
  final String slug;
  final String iconName;
  final String colorHex;
  final bool isActive;

  factory TreatmentCategory.fromJson(Map<String, dynamic> json) {
    return TreatmentCategory(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      iconName: json['icon_name'] as String? ?? 'medical_services',
      colorHex: json['color_hex'] as String? ?? '#0EA5E9',
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [id, name, slug, colorHex, isActive];
}

class DentalProcedure extends Equatable {
  const DentalProcedure({
    required this.id,
    required this.categoryId,
    required this.code,
    required this.name,
    this.description = '',
    this.defaultPrice = 0,
    this.estimatedMinutes = 30,
    this.categoryName = '',
    this.isActive = true,
  });

  final String id;
  final String categoryId;
  final String code;
  final String name;
  final String description;
  final double defaultPrice;
  final int estimatedMinutes;
  final String categoryName;
  final bool isActive;

  factory DentalProcedure.fromJson(Map<String, dynamic> json) {
    final catMap = json['treatment_categories'] as Map<String, dynamic>?;
    return DentalProcedure(
      id: json['id'] as String? ?? '',
      categoryId: json['category_id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      defaultPrice: (json['default_price'] as num?)?.toDouble() ?? 0,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 30,
      categoryName: catMap?['name'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [id, code, name, defaultPrice, estimatedMinutes];
}
