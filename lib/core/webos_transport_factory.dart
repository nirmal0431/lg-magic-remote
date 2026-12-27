import 'tv_transport.dart';
import 'webos_stub_transport.dart'
    if (dart.library.io) 'webos_io_transport.dart';

/// Creates the platform-appropriate real LG webOS transport.
TvTransport createWebOsTransport() => createPlatformTransport();
