import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/errors/app_error.dart';

DioException dioError(int status, Object? body) {
  final o = RequestOptions(path: '/x');
  return DioException(requestOptions: o, response: Response(requestOptions: o, statusCode: status, data: body), type: DioExceptionType.badResponse);
}

Map<String, Object> body(String code, [Object? details]) => {
      'error': {'code': code, 'message': 'm', 'details': ?details},
    };

void main() {
  test('maps by code, never by status alone', () {
    expect(appErrorFrom(dioError(429, body('AUTH_RATE_LIMITED'))), isA<AuthRateLimitedError>());
    expect(appErrorFrom(dioError(429, body('AI_LIMIT_REACHED'))), isA<AiLimitReachedError>());
    expect(appErrorFrom(dioError(401, body('INVALID_CREDENTIALS'))), isA<InvalidCredentialsError>());
    expect(appErrorFrom(dioError(403, body('EMAIL_NOT_VERIFIED'))), isA<EmailNotVerifiedError>());
    expect(appErrorFrom(dioError(400, body('LINK_EXPIRED'))), isA<LinkExpiredError>());
    expect(appErrorFrom(dioError(401, body('SESSION_EXPIRED'))), isA<SessionExpiredError>());
    expect(appErrorFrom(dioError(404, body('CAPSULE_NOT_FOUND'))), isA<NotFoundError>());
    expect(appErrorFrom(dioError(409, body('NOT_DRAFT'))), isA<NotDraftError>());
    expect(appErrorFrom(dioError(413, body('FILE_TOO_LARGE'))), const FileRejectedError(FileRejectReason.tooLarge));
    expect(appErrorFrom(dioError(400, body('PHOTO_LIMIT_REACHED'))), const FileRejectedError(FileRejectReason.limitReached));
  });

  test('validation codes carry their fields', () {
    final e = appErrorFrom(dioError(400, body('MISSING_FIELDS', {'fields': ['cover', 'message']}))) as ValidationError;
    expect(e.fields, ['cover', 'message']);
    expect((appErrorFrom(dioError(400, body('WEAK_PASSWORD'))) as ValidationError).fields, ['password']);
  });

  test('Auth rate limit is not the AI limit', () {
    final auth = messageFor(appErrorFrom(dioError(429, body('AUTH_RATE_LIMITED'))));
    expect(auth, 'Too many attempts. Wait a few minutes and try again.');
    expect(auth, isNot(contains('AI')));
  });

  test('no connection is offline; anything else is unknown and reported', () {
    final o = RequestOptions(path: '/x');
    expect(appErrorFrom(DioException.connectionError(requestOptions: o, reason: 'down')), isA<OfflineError>());
    Object? reported;
    final e = appErrorFrom(StateError('boom'), report: (err, _) => reported = err);
    expect(e, isA<UnknownError>());
    expect(reported, isA<StateError>());
    expect(messageFor(e), 'Something went wrong. Please try again.');
  });
}
