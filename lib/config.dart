/// Base URL of the Django REST Framework backend.
///
/// Defaults to `http://10.0.2.2:8000` (alamat mesin lokal yang dapat diakses
/// dari Android emulator). Timpa dengan `--dart-define` sesuai target:
/// - Chrome / adb reverse: `--dart-define=API_BASE_URL=http://localhost:8000`
/// - Backend ter-deploy: `--dart-define=API_BASE_URL=https://<domain-kamu>`
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);
