class CustomerFailure implements Exception {
  const CustomerFailure(this.message, {this.status, this.unknown = false});
  final String message;
  final int? status;
  final bool unknown;
  bool get conflict => status == 409;
  // Existing customer REST Zod responses serialize issues as "path: message".
  // Preserve those verified field paths without changing the browser contract.
  Map<String, String> get fieldErrors => status != 400
      ? const {}
      : {
          for (final m in RegExp(
            r'(?:^| )([A-Za-z][A-Za-z0-9_.]*): (.*?)(?= [A-Za-z][A-Za-z0-9_.]*: |$)',
          ).allMatches(message))
            m.group(1)!: m.group(2)!,
        };
  @override
  String toString() => message;
}
