import '../../../features/auth/auth_service.dart';
import 'favorites_repository.dart';

/// Instance bersama untuk seluruh aplikasi.
final favoritesRepository = FavoritesRepository(
  client: apiClient,
);
