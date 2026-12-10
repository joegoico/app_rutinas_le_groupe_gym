import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';

void main() {
  group('AlumnoSession', () {
    test('calcula nombreCompleto, iniciales y preserva mail correctamente', () {
      final session = AlumnoSession(
        idAlumno: '6e1a3466-c62f-4753-90c1-526238d1c831',
        nombre: 'Fer',
        apellido: 'Rojas',
        mail: 'rojasfermin2012@gmail.com',
        authenticatedAt: DateTime.utc(2026, 12, 3, 18, 0),
      );

      expect(session.nombreCompleto, 'Fer Rojas');
      expect(session.iniciales, 'FR');
      expect(session.mail, 'rojasfermin2012@gmail.com');
    });

    test(
      'soporta nombres con espacios extra al calcular iniciales e igualdad por valor',
      () {
        final t = DateTime.utc(2026, 12, 3, 18, 0);
        final a = AlumnoSession(
          idAlumno: '88160b3b-9469-438d-9ed9-a5b9af004121',
          nombre: '  Morena ',
          apellido: ' Martinez ',
          mail: 'morenavillanuevamartinez@gmail.com',
          authenticatedAt: t,
        );
        final b = AlumnoSession(
          idAlumno: '88160b3b-9469-438d-9ed9-a5b9af004121',
          nombre: '  Morena ',
          apellido: ' Martinez ',
          mail: 'morenavillanuevamartinez@gmail.com',
          authenticatedAt: t,
        );

        expect(a.nombreCompleto, 'Morena Martinez');
        expect(a.iniciales, 'MM');
        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
      },
    );
  });
}
