import 'dart:ui' show Offset;

/// Una segnalazione della community: dove si trova una carta.
/// `pos` è in coordinate della mappa (0..390 × 0..844, come il prototipo).
/// Per ora i dati sono di esempio e locali; con il backend arriveranno
/// dal server e il testo verrà tradotto sul telefono.
class Spot {
  final String id;
  final String cardId;
  final Offset pos;
  final String area;
  final String textEn;
  final String textIt;
  final String author;
  final String ago;
  final int confirmations;

  const Spot({
    required this.id,
    required this.cardId,
    required this.pos,
    required this.area,
    required this.textEn,
    required this.textIt,
    required this.author,
    required this.ago,
    required this.confirmations,
  });

  bool get verified => confirmations >= 10;
}

/// Gruppo di segnalazioni vicine (mostrato come quadrato con il numero).
class SpotCluster {
  final Offset pos;
  final int count;
  const SpotCluster(this.pos, this.count);
}

/// Dati di esempio per costruire e provare la mappa.
class SampleSpots {
  static const spots = [
    Spot(
      id: 's1', cardId: 'fla-04', pos: Offset(236, 452), area: 'Vice City',
      textEn: 'Back room of the diner by the beach strip, on the counter next to the register.',
      textIt: 'Retro della tavola calda vicino al lungomare, sul bancone accanto alla cassa.',
      author: 'neonrunner', ago: '2h', confirmations: 14,
    ),
    Spot(
      id: 's2', cardId: 'nar-02', pos: Offset(318, 404), area: 'Vice Beach',
      textEn: 'Marina workshop, inside the red toolbox on the top shelf. The side door is open at night.',
      textIt: 'Officina della marina, dentro la cassetta degli attrezzi rossa sullo scaffale alto. Di notte la porta laterale è aperta.',
      author: 'gatorqueen', ago: '5h', confirmations: 11,
    ),
    Spot(
      id: 's3', cardId: 'fla-09', pos: Offset(78, 150), area: 'Leonard County',
      textEn: 'Yellow phone box outside the gas station on the county road.',
      textIt: 'Cabina telefonica gialla fuori dalla stazione di servizio sulla strada provinciale.',
      author: 'lumberjack_ty', ago: '40m', confirmations: 2,
    ),
    Spot(
      id: 's4', cardId: 'pou-01', pos: Offset(210, 268), area: 'Kelly County',
      textEn: 'Under the bleachers of the high school field, next to the scoreboard.',
      textIt: 'Sotto le tribune del campo della scuola superiore, vicino al tabellone.',
      author: 'saltydog', ago: '1d', confirmations: 23,
    ),
    Spot(
      id: 's5', cardId: 'fla-07', pos: Offset(196, 756), area: 'Keys',
      textEn: 'Bait shop on the second key, on the shelf behind the fishing rods.',
      textIt: 'Negozio di esche sulla seconda isola, sullo scaffale dietro le canne da pesca.',
      author: 'saltydog', ago: '3d', confirmations: 31,
    ),
  ];

  static const clusters = [
    SpotCluster(Offset(250, 520), 13),
    SpotCluster(Offset(214, 412), 6),
    SpotCluster(Offset(92, 420), 4),
    SpotCluster(Offset(268, 580), 8),
    SpotCluster(Offset(150, 220), 3),
  ];
}
