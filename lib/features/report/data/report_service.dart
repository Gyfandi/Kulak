
import '../../../features/auth/auth_service.dart';
import 'report_repository.dart';

/// Repository laporan menggunakan ApiClient bersama.
final reportRepository = ReportRepository(client: apiClient);
