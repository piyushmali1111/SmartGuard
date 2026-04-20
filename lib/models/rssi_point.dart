class RssiPoint {
  final double value;
  final int timestamp;
  final double variance;

  const RssiPoint({
    required this.value,
    required this.timestamp,
    this.variance = 0.0,
  });

  factory RssiPoint.fromMap(Map<dynamic, dynamic> map) {
    return RssiPoint(
      value: (map['value'] as num?)?.toDouble() ?? -100.0,
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
      variance: (map['variance'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'value': value,
      'timestamp': timestamp,
      'variance': variance,
    };
  }
}

class RssiData {
  final List<RssiPoint> node1;
  final List<RssiPoint> node2;
  final List<RssiPoint> node3;

  const RssiData({
    this.node1 = const [],
    this.node2 = const [],
    this.node3 = const [],
  });

  RssiPoint? get latestNode1 => node1.isNotEmpty ? node1.last : null;
  RssiPoint? get latestNode2 => node2.isNotEmpty ? node2.last : null;
  RssiPoint? get latestNode3 => node3.isNotEmpty ? node3.last : null;

  double calculateVariance(List<RssiPoint> points, {int lastN = 20}) {
    final data = points.length > lastN ? points.sublist(points.length - lastN) : points;
    if (data.isEmpty) return 0.0;
    final mean = data.map((p) => p.value).reduce((a, b) => a + b) / data.length;
    final sumSquaredDiff = data.map((p) => (p.value - mean) * (p.value - mean)).reduce((a, b) => a + b);
    return sumSquaredDiff / data.length;
  }

  double get node1Variance => calculateVariance(node1);
  double get node2Variance => calculateVariance(node2);
  double get node3Variance => calculateVariance(node3);

  RssiData copyWith({
    List<RssiPoint>? node1,
    List<RssiPoint>? node2,
    List<RssiPoint>? node3,
  }) {
    return RssiData(
      node1: node1 ?? this.node1,
      node2: node2 ?? this.node2,
      node3: node3 ?? this.node3,
    );
  }
}
