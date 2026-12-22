import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import 'api_client.dart';

class PrivateFiles {
  PrivateFiles(this.api, this.refresh, {this.role = 'Customer'});
  final ApiClient api;
  final Future<bool> Function() refresh;
  final String role;
  final Set<CancelToken> _requests = {};
  final Set<File> _files = {};
  bool _closed = false;
  Future<File> download(
    String path, {
    required String extension,
    required Set<String> mimeTypes,
    void Function(double)? progress,
  }) async {
    if (_closed ||
        !RegExp(r'^/api/(customer|vendor|communication)/[A-Za-z0-9/_.-]+$')
            .hasMatch(path) ||
        path.contains('..') ||
        !['pdf', 'png', 'jpg', 'csv'].contains(extension)) {
      throw const FormatException('Invalid file request.');
    }
    final cancel = CancelToken();
    _requests.add(cancel);
    try {
      for (var attempt = 0; ; attempt++) {
        Response<ResponseBody> response;
        try {
          response = await api.dio.get<ResponseBody>(
            path,
            options: Options(
              responseType: ResponseType.stream,
              headers: {'X-Communication-Role': role},
            ),
            cancelToken: cancel,
          );
        } on DioException catch (e) {
          if (e.response?.statusCode == 401 &&
              attempt == 0 &&
              await refresh() &&
              !_closed) {
            continue;
          }
          rethrow;
        }
        final mime = response.headers
            .value('content-type')
            ?.split(';')
            .first
            .trim();
        final length = int.tryParse(
          response.headers.value('content-length') ?? '',
        );
        const max = 20 * 1024 * 1024;
        if (!mimeTypes.contains(mime) || (length != null && length > max)) {
          cancel.cancel();
          throw const FormatException('Unexpected document type or size.');
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in response.data!.stream) {
          if (_closed || bytes.length + chunk.length > max) {
            cancel.cancel();
            throw const FormatException('Document exceeds the download limit.');
          }
          bytes.add(chunk);
          if (length != null && length > 0) {
            progress?.call(bytes.length / length);
          }
        }
        final data = bytes.takeBytes();
        if (data.isEmpty ||
            (extension == 'pdf' &&
                (data.length < 5 ||
                    String.fromCharCodes(data.take(5)) != '%PDF-'))) {
          throw const FormatException('The document could not be verified.');
        }
        if (_closed) throw StateError('Account changed.');
        final dir = await getTemporaryDirectory();
        final file = File(
          '${dir.path}/mn_${DateTime.now().microsecondsSinceEpoch}.$extension',
        );
        _files.add(file);
        await file.writeAsBytes(data, flush: true);
        if (_closed) {
          await file.delete();
          throw StateError('Account changed.');
        }
        progress?.call(1);
        return file;
      }
    } finally {
      _requests.remove(cancel);
    }
  }

  Future<void> dispose() async {
    _closed = true;
    for (final c in _requests) {
      c.cancel();
    }
    for (final file in _files) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {
        /* OS may retain an active share handle. */
      }
    }
    _files.clear();
  }
}
