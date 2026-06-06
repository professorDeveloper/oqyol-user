import 'package:equatable/equatable.dart';

class District extends Equatable {
  final String id;
  final String name;
  final String regionId;

  const District({
    required this.id,
    required this.name,
    required this.regionId,
  });

  @override
  List<Object?> get props => [id, name, regionId];
}
