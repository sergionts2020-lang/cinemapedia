import 'dart:async';

import 'package:cinemapedia/config/helpers/human_formats.dart';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cinemapedia/domain/entities/movie.dart';

typedef SearchMoviesCallback = Future<List<Movie>> Function(String query);

/* INFO

  🧱 1. Propiedades principales del delegate
  -------------------------------------------------------------------------------
  final SearchMoviesCallback searchMovies;
  List<Movie> initialMovies;
    
  StreamController<List<Movie>> debouncedMovies = StreamController.broadcast();
  StreamController<bool> isLoadingStream = StreamController.broadcast();
  Timer? _debounceTimer;
  _______________
  ✔ searchMovies
  ---------------
  Es un callback que recibe un query: String y devuelve un Future<List<Movie>>.
  Este es el motor real de búsqueda.

  ________________
  ✔ initialMovies
  ----------------
  Lista que aparece al entrar a la pantalla (o cuando no se ha escrito nada).

  __________________
  ✔ debouncedMovies
  ------------------
  Stream donde emites las películas tras aplicar debounce.
  Lo usan los StreamBuilder para actualizar la UI.

  __________________
  ✔ isLoadingStream
  ------------------
  Stream que dice si estamos cargando resultados.
  Sirve para animar el icono del AppBar (spinner/refresh).

  _________________
  ✔ _debounceTimer
  -----------------
  Temporizador que evita disparar la búsqueda en cada tecla.




  ⭐ RESUMEN VISUAL
  -------------------------------------------------------------------------------

      Usuario escribe → _onQueryChanged() →
          -> espera 500ms →
              -> searchMovies(query) →
                  -> debouncedMovies.add(movies) →
                      -> StreamBuilder recibe movies →
                          -> ListView de resultados

      Cuando seleccionas una película:
      clearStreams()
      close(context, movie)

      Y el resultado vuelve a la pantalla original.

  -------------------------------------------------------------------------------

*/
class SearchMovieDelegate extends SearchDelegate<Movie?> {
  final SearchMoviesCallback searchMovies;
  List<Movie> initialMovies;

  StreamController<List<Movie>> debouncedMovies = StreamController.broadcast();
  StreamController<bool> isLoadingStream = StreamController.broadcast();

  Timer? _debounceTimer;

  /* INFO

    ⚙️ Constructor
    
    Aquí se define:
    - qué función busca películas
    - qué se muestra al inicio
    - qué etiqueta aparece en el campo de búsqueda

  */
  SearchMovieDelegate({
    required this.searchMovies,
    required this.initialMovies,
  }) : super(
          searchFieldLabel: 'Buscar películas',
          // textInputAction: TextInputAction.done
        );

  /* INFO
    
    🔁 Método clearStreams()
    
    Limpia el stream cuando cierras el buscador (BUENA PRÁCTICA).
  
  */
  void clearStreams() {
    debouncedMovies.close();
  }

  /* INFO

    ⏱️ 4. Debounce — el corazón del delegate
    
    🔍 ¿Qué hace?

    - Marca el estado como cargando.
    - Cancela un debounce previo si existía.
    - Crea un timer de 500 ms.
    - Tras los 500 ms sin escribir:
        · Llama a searchMovies(query)
        · Emite la lista en el stream
        · Actualiza initialMovies
        · Notifica que ya no está cargando


    🎯 Beneficio

    No buscas por cada letra → solo cuando el usuario deja de teclear.
  */
  void _onQueryChanged(String query) {
    isLoadingStream.add(true);

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      // if ( query.isEmpty ) {
      //   debouncedMovies.add([]);
      //   return;
      // }

      final movies = await searchMovies(query);
      initialMovies = movies;
      debouncedMovies.add(movies);
      isLoadingStream.add(false);
    });
  }

  /* INFO
  
    📦 5. Construcción de resultados y sugerencias

    🔍 ¿Qué hace?

    - Escucha el stream de películas.
    - Muestra una lista animada y actualizada en tiempo real.
    - Cuando seleccionas una película:
      · Limpia los streams.
      · Cierra el buscador enviando el resultado (movie).

  */
  Widget buildResultsAndSuggestions() {
    return StreamBuilder(
      initialData: initialMovies,
      stream: debouncedMovies.stream,
      builder: (context, snapshot) {
        final movies = snapshot.data ?? [];

        return ListView.builder(
          itemCount: movies.length,
          itemBuilder: (context, index) => _MovieItem(
            movie: movies[index],
            onMovieSelected: (context, movie) {
              clearStreams();
              close(context, movie);
            },
          ),
        );
      },
    );
  }

  // @override
  // String get searchFieldLabel => 'Buscar película';
  /* INFO
    
    🎛 6. Acciones del AppBar (buildActions)

    Si isLoading == true    →   animación girando
    Si query no está vacío  →   botón para borrar

  */
  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      StreamBuilder(
        initialData: false,
        stream: isLoadingStream.stream,
        builder: (context, snapshot) {
          if (snapshot.data ?? false) {
            return SpinPerfect(
              duration: const Duration(seconds: 20),
              spins: 10,
              infinite: true,
              child: IconButton(
                  onPressed: () => query = '',
                  icon: const Icon(Icons.refresh_rounded)),
            );
          }

          return FadeIn(
            animate: query.isNotEmpty,
            child: IconButton(
                onPressed: () => query = '', icon: const Icon(Icons.clear)),
          );
        },
      ),
    ];
  }

  /* INFO
    
    🔙 7. Icono de retroceso (buildLeading)

    Cierra la búsqueda devolviendo null.

  */
  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
        onPressed: () {
          clearStreams();
          close(context, null);
        },
        icon: const Icon(Icons.arrow_back_ios_new_rounded));
  }

  /* INFO

    🔎 8. Resultados (buildResults)

    Flutter llama esto cuando el usuario envía (ENTER).

  */
  @override
  Widget buildResults(BuildContext context) {
    return buildResultsAndSuggestions();
  }

  /* INFO
  
  ✍️ 9. Sugerencias mientras escribes (buildSuggestions)

  Cada vez que cambia el texto:
  - se ejecuta _onQueryChanged → debounce
  - se reconstruye el StreamBuilder
  
  */
  @override
  Widget buildSuggestions(BuildContext context) {
    _onQueryChanged(query);
    return buildResultsAndSuggestions();
  }
}

/* INFO
  
  🎬 10. Widget _MovieItem

  - Toca para seleccionar una película.
  - Muestra:
    · Imagen del poster
    · Título
    · Overview reducido
    · Rating con estrella

  Bien estructurado, eficiente y bonito visualmente.

*/
class _MovieItem extends StatelessWidget {
  final Movie movie;
  final Function onMovieSelected;

  const _MovieItem({required this.movie, required this.onMovieSelected});

  @override
  Widget build(BuildContext context) {
    final textStyles = Theme.of(context).textTheme;
    final size = MediaQuery.of(context).size;

    return GestureDetector(
      onTap: () {
        onMovieSelected(context, movie);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          children: [
            // Image
            SizedBox(
              width: size.width * 0.2,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  movie.posterPath,
                  loadingBuilder: (context, child, loadingProgress) =>
                      FadeIn(child: child),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Description
            SizedBox(
              width: size.width * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.title, style: textStyles.titleMedium),
                  (movie.overview.length > 100)
                      ? Text('${movie.overview.substring(0, 100)}...')
                      : Text(movie.overview),
                  Row(
                    children: [
                      Icon(Icons.star_half_rounded,
                          color: Colors.yellow.shade800),
                      const SizedBox(width: 5),
                      Text(
                        HumanFormats.number(movie.voteAverage, 1),
                        style: textStyles.bodyMedium!
                            .copyWith(color: Colors.yellow.shade900),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
