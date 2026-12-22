/// Dio owns the single bounded retry for safe GETs. Provider-level automatic
/// retries would repeat 400/401/429 responses and service view tracking.
Duration? noAutomaticProviderRetry(int retryCount, Object error) => null;
