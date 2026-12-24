import 'package:supabase_flutter/supabase_flutter.dart';

class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => message;
}

class AuthAppException extends AppException {
  const AuthAppException(super.message, {super.code, super.cause});
}

class PermissionDeniedException extends AppException {
  const PermissionDeniedException(
    super.message, {
    super.code = '42501',
    super.cause,
  });
}

class DuplicateRecordException extends AppException {
  const DuplicateRecordException(
    super.message, {
    super.code = '23505',
    super.cause,
  });
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.code, super.cause});
}

class NetworkException extends AppException {
  const NetworkException(super.message, {super.code, super.cause});
}

class NotFoundException extends AppException {
  const NotFoundException(super.message, {super.code, super.cause});
}

class ErrorMapper {
  ErrorMapper._();

  static AppException from(Object error) {
    if (error is AppException) return error;

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return AuthAppException(
          'E-posta veya şifre hatalı. Lütfen bilgilerinizi kontrol edin.',
          code: error.statusCode,
          cause: error,
        );
      }
      if (msg.contains('already registered') ||
          msg.contains('already exists') ||
          msg.contains('user_already_exists')) {
        return AuthAppException(
          'Bu e-posta adresiyle kayıtlı bir hesap zaten var.',
          code: error.statusCode,
          cause: error,
        );
      }
      if (msg.contains('rate limit') || msg.contains('too many requests')) {
        return AuthAppException(
          'Çok fazla deneme yapıldı. Lütfen biraz bekleyip tekrar deneyin.',
          code: error.statusCode,
          cause: error,
        );
      }
      if (msg.contains('same_password') ||
          msg.contains('different from the old password') ||
          msg.contains('same password')) {
        return AuthAppException(
          'Yeni şifre eski şifrenizle aynı olamaz. Lütfen farklı bir şifre girin.',
          code: error.statusCode,
          cause: error,
        );
      }
      if (msg.contains('nonce') ||
          msg.contains('reauthentication') ||
          msg.contains('otp') ||
          msg.contains('token has expired') ||
          msg.contains('invalid token')) {
        return AuthAppException(
          'Doğrulama kodu geçersiz veya süresi dolmuş. Lütfen yeni kod isteyip tekrar deneyin.',
          code: error.statusCode,
          cause: error,
        );
      }
      if (msg.contains('email not confirmed')) {
        return AuthAppException(
          'Lütfen e-posta adresinize gönderilen doğrulama bağlantısını onaylayın.',
          code: error.statusCode,
          cause: error,
        );
      }
      return AuthAppException(
        'Kimlik doğrulama hatası: ${error.message}',
        code: error.statusCode,
        cause: error,
      );
    }

    if (error is PostgrestException) {
      if (error.code == '42501') {
        return PermissionDeniedException(
          'Bu işlem için yetkiniz bulunmuyor (Sunucu güvenlik kuralı engeli).',
          code: error.code,
          cause: error,
        );
      }
      if (error.code == '23505') {
        return DuplicateRecordException(
          'Bu kayıt zaten mevcut. Mükerrer işlem yapılamaz.',
          code: error.code,
          cause: error,
        );
      }
      if (error.code == 'PGRST116') {
        return NotFoundException(
          'Aranan kayıt bulunamadı veya erişim yetkiniz yok.',
          code: error.code,
          cause: error,
        );
      }
      return AppException(
        error.message.isNotEmpty
            ? error.message
            : 'Veritabanı işlemi sırasında bir hata oluştu.',
        code: error.code,
        cause: error,
      );
    }

    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('timed out')) {
      return NetworkException(
        'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edip tekrar deneyin.',
        cause: error,
      );
    }

    return AppException(
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
      cause: error,
    );
  }
}
