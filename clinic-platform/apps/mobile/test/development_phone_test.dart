import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:clinic_mobile/core/network/api_client.dart';
import 'package:clinic_mobile/features/authentication/data/repositories/supabase_auth_repository.dart';

void main() {
  test(
    'demo phone flow installs a real SDK session without requesting phone OTP or SMS',
    () async {
      final payload = {
        'sub': '10000000-0000-4000-8000-000000000001',
        'exp':
            DateTime.now()
                .add(const Duration(hours: 1))
                .millisecondsSinceEpoch ~/
            1000,
        'role': 'authenticated',
      };
      String encode(Object data) =>
          base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
      final jwt =
          '${encode({'alg': 'HS256', 'typ': 'JWT'})}.${encode(payload)}.${encode('test-signature')}';
      final requests = <String>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-public-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          requests.add(r.url.path);
          return http.Response(
            jsonEncode({
              'id': payload['sub'],
              'aud': 'authenticated',
              'role': 'authenticated',
              'phone': '12025550123',
              'created_at': '2026-11-11T00:00:00Z',
              'app_metadata': {},
              'user_metadata': {},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final calls = <RequestOptions>[],
          dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            calls.add(o);
            h.resolve(
              Response(
                requestOptions: o,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': o.path.endsWith('/verify')
                      ? {
                          'phone': '+12025550123',
                          'access_token': jwt,
                          'refresh_token': 'test-refresh',
                        }
                      : {'sent': false},
                },
              ),
            );
          },
        ),
      );
      final repo = SupabaseAuthRepository(
        client,
        smsEnabled: false,
        developmentApi: ApiClient('', transport: dio),
      );
      expect(repo.configured, true);
      await repo.sendOtp('+12025550123');
      final identity = await repo.verifyOtp('+12025550123', '123456');
      expect(identity.id, payload['sub']);
      expect(repo.accessToken, jwt);
      expect(client.auth.currentSession, isNotNull);
      expect(calls.map((o) => o.path), ['/dev-auth/otp', '/dev-auth/verify']);
      expect(requests.every((p) => p.endsWith('/user')), true);
      expect(calls.last.data, {'phone': '+12025550123', 'code': '123456'});
      await client.dispose();
    },
  );
}
