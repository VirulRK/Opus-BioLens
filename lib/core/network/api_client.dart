/// Abstract HTTP client contract for connecting to the Python FastAPI + MongoDB backend on Azure.
abstract interface class ApiClient {
  Future<Map<String, dynamic>> get(String path, {Map<String, String>? headers});
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  });
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String filePath,
    Map<String, String>? fields,
  });
}

class StubApiClient implements ApiClient {
  const StubApiClient();

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? headers,
  }) async {
    return <String, dynamic>{'status': 'mock', 'path': path};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    return <String, dynamic>{'status': 'mock', 'path': path, 'payload': body};
  }

  @override
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String filePath,
    Map<String, String>? fields,
  }) async {
    return <String, dynamic>{
      'status': 'mock',
      'path': path,
      'filePath': filePath,
    };
  }
}
