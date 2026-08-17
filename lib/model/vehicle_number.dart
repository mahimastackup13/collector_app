class VehicleNumber {
  final int id;
  final String number;
  final int vehicleModel;

  VehicleNumber({
    required this.id,
    required this.number,
    required this.vehicleModel,
  });

  factory VehicleNumber.fromJson(Map<String, dynamic> json) {
    return VehicleNumber(
      id: json['id'] as int,
      number: json['number'] as String,
      vehicleModel: json['vehicle_model'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'vehicle_model': vehicleModel,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VehicleNumber &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
