class ConsumptionModel {
  int? id;
  final String userName;
  final double consumedEnergy;
  final DateTime timestamp;

  ConsumptionModel({
    this.id,
    required this.userName,
    required this.consumedEnergy,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userName': userName,
      'consumedEnergy': consumedEnergy,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ConsumptionModel.fromMap(Map<String, dynamic> map) {
    return ConsumptionModel(
      id: map['id'],
      userName: map['userName'],
      consumedEnergy: map['consumedEnergy'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}