import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/home_address_local_storage.dart';
import '../../domain/entities/home_address.dart';

class HomeAddressCubit extends Cubit<HomeAddress?> {
  HomeAddressCubit(this._storage) : super(_storage.read());

  final HomeAddressLocalStorage _storage;

  Future<void> save(HomeAddress address) async {
    await _storage.save(address);
    emit(address);
  }

  Future<void> clear() async {
    await _storage.clear();
    emit(null);
  }

  void reload() => emit(_storage.read());
}
