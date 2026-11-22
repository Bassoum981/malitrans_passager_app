class PassagerModel {
  final int id;
  final String nomComplet;
  final String email;
  final String role;
  final String statut;

  const PassagerModel({
    required this.id,
    required this.nomComplet,
    required this.email,
    required this.role,
    required this.statut,
  });

  factory PassagerModel.fromJson(Map<String, dynamic> json) {
    final source = (json['utilisateur'] is Map<String, dynamic>)
        ? json['utilisateur'] as Map<String, dynamic>
        : (json['passager'] is Map<String, dynamic>)
        ? json['passager'] as Map<String, dynamic>
        : json;

    final rawId = source['id'] ??
        source['passagerId'] ??
        source['utilisateurId'] ??
        json['id'] ??
        json['passagerId'];

    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final combinedName =
    '${source['prenom'] ?? ''} ${source['nom'] ?? ''}'.trim();
    final resolvedNomComplet = (source['nomComplet'] ??
        source['nom_complet'] ??
        json['nomComplet'] ??
        (combinedName.isNotEmpty ? combinedName : source['email'] ?? ''))
    as String;

    return PassagerModel(
      id: parsedId,
      nomComplet: resolvedNomComplet,
      email: (source['email'] ?? json['email'] ?? '') as String,
      role: (source['role'] ?? json['role'] ?? '') as String,
      statut: (source['statut'] ?? json['statut'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nomComplet': nomComplet,
      'email': email,
      'role': role,
      'statut': statut,
    };
  }
}