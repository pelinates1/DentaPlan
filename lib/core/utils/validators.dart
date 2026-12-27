import '../constants/rbac_constants.dart';

class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'E-posta adresi zorunludur.';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Geçerli bir e-posta adresi girin.';
    }
    return null;
  }

  static String? patientRegistrationEmail(String? value) {
    final base = email(value);
    if (base != null) return base;
    if (CorporateEmailRules.isReservedCorporateEmail(value ?? '')) {
      return 'Kurumsal klinik e-postaları (@dr / @sekreter / @admin) yalnızca Klinik Müdürü tarafından oluşturulabilir.';
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Şifre zorunludur.';
    if (text.length < 8) return 'Şifre en az 8 karakter olmalıdır.';
    if (!RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(text)) {
      return 'Şifre en az bir büyük harf içermelidir.';
    }
    if (!RegExp(r'[0-9]').hasMatch(text)) {
      return 'Şifre en az bir rakam içermelidir.';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Şifre zorunludur.';
    return null;
  }

  static String? requiredField(String? value, {String label = 'Bu alan'}) {
    if ((value?.trim() ?? '').isEmpty) return '$label zorunludur.';
    return null;
  }

  static String? minLength(String? value, int min, {String label = 'Bu alan'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length < min) {
      return '$label en az $min karakter olmalıdır.';
    }
    return null;
  }

  static String? phone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 13) {
      return 'Geçerli bir telefon numarası girin.';
    }
    return null;
  }

  static String? positiveNumber(String? value, {String label = 'Değer'}) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.'));
    if (parsed == null || parsed < 0) {
      return '$label geçerli bir sayı olmalıdır.';
    }
    return null;
  }
}
