import 'package:fsrs/fsrs.dart' as fsrs;

enum Grade {
  lupa('Lupa'),
  sulit('Sulit'),
  ingat('Ingat'),
  mudah('Mudah');

  const Grade(this.label);
  final String label;

  fsrs.Rating toRating() => switch (this) {
        Grade.lupa => fsrs.Rating.again,
        Grade.sulit => fsrs.Rating.hard,
        Grade.ingat => fsrs.Rating.good,
        Grade.mudah => fsrs.Rating.easy,
      };
}
