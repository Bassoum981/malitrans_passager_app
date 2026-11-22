class ApiConstants {
  ApiConstants._();

  static const String baseUrl = String.fromEnvironment(
    'MALITRANS_API_URL',
    defaultValue: 'http://127.0.0.1:8080/api',
  );

  static const String loginEndpoint = '/auth/connexion';
  static const String titresTransportEndpoint = '/titres-transport';
  static const String souscrireTitreEndpoint = '/titres-transport/souscrire';

  static String titresByPassagerEndpoint(int passagerId) =>
      '/titres-transport/passager/$passagerId';
}