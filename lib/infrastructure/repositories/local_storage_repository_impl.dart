import 'package:cinemapedia/domain/datasources/local_storage_datasource.dart';
import 'package:cinemapedia/domain/entities/movie.dart';
import 'package:cinemapedia/domain/repositories/local_storage_repository.dart';

/* INFO 

  Ejemplo del flujo de providers y local data para saber si es una película de las favoritas

  ? final isFavoriteFuture = ref.watch(isFavoriteMovieProvider(movie.id));
  
  ------------------------> is_favorite_movie_provider.dart
  ?  final isFavoriteMovieProvider = FutureProvider.family<bool, int>((
  ?    ref,
  ?    movieId,
  ?  ) {
  ?    final localStorageRepository = ref.watch(localStorageRepositoryProvider);
  ?    return localStorageRepository.isFavoriteMovie(movieId);
  ?  });

  ------------------------> local_storage_repository_provider.dart
  ?  final localStorageRepositoryProvider = Provider((ref) {
  ?    return LocalStorageRepositoryImpl(DriftDatasource());
  ?  });

  ------------------------> local_storage_repository_impl + drift_datasource (extendiendo de sus respectivas clases abstractas)
  ?  class LocalStorageRepositoryImpl extends LocalStorageRepository {
  ?    final LocalStorageDatasource datasource;
  ?
  ?    LocalStorageRepositoryImpl(this.datasource);
  ?
  ?    @override
  ?    Future<bool> isFavoriteMovie(int movieId) {
  ?      return datasource.isFavoriteMovie(movieId);
  ?  }
  

  * RESUMEN DEL FLUJO *

  * ref.watch(isFavoriteMovieProvider(movie.id));
  *   ---> ref.watch(localStorageRepositoryProvider).isFavoriteMovie(movieId);
  *     ---> LocalStorageRepositoryImpl(DriftDatasource());
  *       ---> datasource.isFavoriteMovie(movieId);

*/

class LocalStorageRepositoryImpl extends LocalStorageRepository {
  final LocalStorageDatasource datasource;

  LocalStorageRepositoryImpl(this.datasource);

  @override
  Future<bool> isFavoriteMovie(int movieId) {
    return datasource.isFavoriteMovie(movieId);
  }

  @override
  Future<List<Movie>> loadFavoriteMovies({int limit = 10, int offset = 0}) {
    return datasource.loadFavoriteMovies(limit: limit, offset: offset);
  }

  @override
  Future<void> toggleFavoriteMovie(Movie movie) {
    return datasource.toggleFavoriteMovie(movie);
  }
}
