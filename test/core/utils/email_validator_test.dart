import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/core/utils/email_validator.dart';

void main() {
  group('EmailValidator', () {
    test('normalize aplica trim y convierte a minúsculas', () {
      expect(
        EmailValidator.normalize('  Alumno.Gym@Email.COM  '),
        'alumno.gym@email.com',
      );
      expect(
        EmailValidator.normalize('\tROJASFERMIN2012@GMAIL.COM\n'),
        'rojasfermin2012@gmail.com',
      );
    });

    test('isValid acepta formatos de correo electrónico válidos', () {
      expect(EmailValidator.isValid('alumno@email.com'), isTrue);
      expect(EmailValidator.isValid('  Morena.Martinez+1@Gmail.com '), isTrue);
      expect(EmailValidator.isValid('socio_2026@legroupegym.com.ar'), isTrue);
    });

    test('isValid rechaza cadenas vacías o formatos de correo inválidos', () {
      expect(EmailValidator.isValid(''), isFalse);
      expect(EmailValidator.isValid('   '), isFalse);
      expect(EmailValidator.isValid('40123456'), isFalse);
      expect(EmailValidator.isValid('alumno@'), isFalse);
      expect(EmailValidator.isValid('@email.com'), isFalse);
      expect(EmailValidator.isValid('alumno@email'), isFalse);
      expect(EmailValidator.isValid('alumno@email.c'), isFalse);
      expect(EmailValidator.isValid('alumno con espacios@email.com'), isFalse);
    });
  });
}
