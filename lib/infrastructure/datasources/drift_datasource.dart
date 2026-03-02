import 'package:drift/drift.dart' as drift;
import 'package:cinemapedia/config/database/database.dart';
import 'package:cinemapedia/domain/datasources/local_storage_datasource.dart';
import 'package:cinemapedia/domain/entities/movie.dart';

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

class DriftDatasource extends LocalStorageDatasource {
  final AppDatabase database;

  DriftDatasource([AppDatabase? databaseToUse])
    : database = databaseToUse ?? db;

  @override
  Future<bool> isFavoriteMovie(int movieId) async {
    // Construir el query
    final query = database.select(database.favoriteMovies)..where((table) => table.movieId.equals(movieId));

    // Ejecutar el query
    final favoriteMovie = await query.getSingleOrNull();

    // Retornar el resultado
    return favoriteMovie != null;
  }

  @override
  Future<List<Movie>> loadFavoriteMovies({
    int limit = 10,
    int offset = 0,
  }) async {
    // Query
    final query = database.select(database.favoriteMovies)
      ..limit(limit, offset: offset);

    // Ejecutar el query
    final favoriteMovieRows = await query.get();

    final movies = favoriteMovieRows
        .map(
          (row) => Movie(
            adult: false,
            backdropPath: row.backdropPath,
            genreIds: const [],
            id: row.movieId,
            originalLanguage: '',
            originalTitle: row.originalTitle,
            overview: '',
            popularity: 0,
            posterPath: row.posterPath,
            releaseDate: DateTime.now(),
            title: row.title,
            video: false,
            voteAverage: row.voteAverage,
            voteCount: 0,
          ),
        )
        .toList();

    return movies;
  }

  @override
  Future<void> toggleFavoriteMovie(Movie movie) async {
    final isFavorite = await isFavoriteMovie(movie.id);

    if (isFavorite) {
      final deleteQuery = database.delete(database.favoriteMovies)
        ..where((table) => table.movieId.equals(movie.id));

      await deleteQuery.go();
      return;
    }

    await database
        .into(database.favoriteMovies)
        .insert(
          FavoriteMoviesCompanion.insert(
            movieId: movie.id,
            backdropPath: movie.backdropPath,
            originalTitle: movie.originalTitle,
            posterPath: movie.posterPath,
            title: movie.title,
            voteAverage: drift.Value(movie.voteAverage),
          ),
        );
  }
}
