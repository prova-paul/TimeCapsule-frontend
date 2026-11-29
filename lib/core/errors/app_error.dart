import 'package:dio/dio.dart';

/// Every failure a screen can show. Repositories map API errors here **by code only** (ADR-0010).
sealed class AppError implements Exception {
  const AppError();
}

final class ValidationError extends AppError {
  const ValidationError(this.code, this.fields);
  final String code;
  final List<String> fields;
}

final class NotDraftError extends AppError {
  const NotDraftError();
}

final class NotFoundError extends AppError {
  const NotFoundError();
}

enum FileRejectReason { tooLarge, wrongType, limitReached, invalid }

final class FileRejectedError extends AppError {
  const FileRejectedError(this.reason);
  final FileRejectReason reason;
}

final class AiLimitReachedError extends AppError {
  const AiLimitReachedError();
}

final class AiUnavailableError extends AppError {
  const AiUnavailableError();
}

final class EmailNotVerifiedError extends AppError {
  const EmailNotVerifiedError();
}

final class InvalidCredentialsError extends AppError {
  const InvalidCredentialsError();
}

final class LinkExpiredError extends AppError {
  const LinkExpiredError();
}

final class AuthRateLimitedError extends AppError {
  const AuthRateLimitedError();
}

final class SessionExpiredError extends AppError {
  const SessionExpiredError();
}

final class OfflineError extends AppError {
  const OfflineError();
}

final class UnknownError extends AppError {
  const UnknownError();
}

List<String> _fields(Object? details) =>
    details is Map && details['fields'] is List ? [for (final f in details['fields'] as List) '$f'] : const [];

/// Maps anything a repository catches; unknown errors go to [report] (scrubbed Sentry path, #3).
AppError appErrorFrom(Object error, {StackTrace? stack, void Function(Object, StackTrace)? report}) {
  if (error is AppError) return error;
  if (error is DioException) {
    final body = error.response?.data;
    final apiError = body is Map ? body['error'] : null;
    if (apiError is Map) {
      final details = apiError['details'];
      final mapped = switch (apiError['code']) {
        'VALIDATION' || 'MISSING_FIELDS' => ValidationError('${apiError['code']}', _fields(details)),
        'INVALID_OPENING_DATE' => const ValidationError('INVALID_OPENING_DATE', ['openingDate']),
        'RECIPIENT_IS_OWNER' => const ValidationError('RECIPIENT_IS_OWNER', ['recipientEmail']),
        'WEAK_PASSWORD' => const ValidationError('WEAK_PASSWORD', ['password']),
        'SAME_PASSWORD' => const ValidationError('SAME_PASSWORD', ['password']),
        'NOT_DRAFT' => const NotDraftError(),
        'CAPSULE_NOT_FOUND' || 'NOT_FOUND' => const NotFoundError(),
        'PHOTO_LIMIT_REACHED' => const FileRejectedError(FileRejectReason.limitReached),
        'FILE_TOO_LARGE' => const FileRejectedError(FileRejectReason.tooLarge),
        'FILE_TYPE_NOT_ALLOWED' => const FileRejectedError(FileRejectReason.wrongType),
        'AI_LIMIT_REACHED' => const AiLimitReachedError(),
        'AI_UNAVAILABLE' => const AiUnavailableError(),
        'EMAIL_NOT_VERIFIED' => const EmailNotVerifiedError(),
        'INVALID_CREDENTIALS' => const InvalidCredentialsError(),
        'LINK_EXPIRED' => const LinkExpiredError(),
        'AUTH_RATE_LIMITED' => const AuthRateLimitedError(),
        'SESSION_EXPIRED' => const SessionExpiredError(),
        _ => null,
      };
      if (mapped != null) return mapped;
    } else if (error.response == null &&
        const [DioExceptionType.connectionError, DioExceptionType.connectionTimeout, DioExceptionType.receiveTimeout, DioExceptionType.sendTimeout]
            .contains(error.type)) {
      return const OfflineError();
    }
  }
  report?.call(error, stack ?? StackTrace.current);
  return const UnknownError();
}

/// User texts from spec › Decisions › Error mapping.
String messageFor(Object error) => switch (error) {
      ValidationError(code: 'WEAK_PASSWORD') => 'Use at least 8 characters, with a letter and a number.',
      ValidationError(code: 'SAME_PASSWORD') => 'Choose a password different from your current one.',
      ValidationError(code: 'RECIPIENT_IS_OWNER') => "That's your own email. Choose 'Myself' instead.",
      ValidationError() => 'Please check the highlighted fields.',
      NotDraftError() => "This capsule is already sealed and can't be changed.",
      NotFoundError() => 'Capsule not found',
      FileRejectedError(reason: FileRejectReason.tooLarge) => 'Larger than 10 MB',
      FileRejectedError(reason: FileRejectReason.wrongType) => 'Not JPG, PNG or WebP',
      FileRejectedError(reason: FileRejectReason.limitReached) => 'Limit of 30 photos reached',
      FileRejectedError() => "This file can't be used",
      AiLimitReachedError() => 'Daily AI limit reached – it resets at midnight. You can still write your message yourself',
      AiUnavailableError() => 'AI is unavailable right now',
      EmailNotVerifiedError() => 'Please verify your email first. Check your inbox for the link.',
      InvalidCredentialsError() => 'Email or password is incorrect.',
      LinkExpiredError() => 'This reset link has expired. Request a new one.',
      AuthRateLimitedError() => 'Too many attempts. Wait a few minutes and try again.',
      SessionExpiredError() => 'Please log in again.',
      OfflineError() => "You're offline. Check your connection and try again.",
      _ => 'Something went wrong. Please try again.',
    };
