/// Only public, source-verified auth error codes can surface server messages.
/// Unknown/internal errors always use a controlled message.
class GraphqlFailure implements Exception {
  const GraphqlFailure(this.code, this.message);
  final String code, message;
  @override
  String toString() => message;
}
