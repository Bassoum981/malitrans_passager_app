class ApiConstants {
  ApiConstants._();

  /// URL de l'API, surchargée au lancement par
  /// `--dart-define=MALITRANS_API_URL=http://10.0.2.2:8080/api`.
  static const String baseUrl = String.fromEnvironment(
    'MALITRANS_API_URL',
    defaultValue: 'http://127.0.0.1:8080/api',
  );

  static const String rolePassager = 'ROLE_PASSAGER';

  // --- Compte ---
  static const String loginEndpoint = '/auth/connexion';
  static const String inscriptionEndpoint = '/auth/passagers/inscription';
  static String passagerEndpoint(int id) => '/auth/passagers/$id';

  // --- Abonnement (vendu en agence : aucun achat dans l'app) ---
  static String titresEndpoint(int passagerId) => '/titres-transport/passager/$passagerId';
  static String qrTitreEndpoint(String codeTitre) =>
      '/titres-transport/${Uri.encodeComponent(codeTitre)}/qr';
  static const String offreActiveEndpoint = '/configurations-abonnement/active';

  // --- Réseau ---
  static const String lignesEndpoint = '/lignes';
  static String ligneEndpoint(int id) => '/lignes/$id';
  static const String trajetsEndpoint = '/trajets';

  // --- Historique ---
  static String billetsEndpoint(int passagerId) => '/billets/passager/$passagerId';
}
