import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/saved_places_storage.dart';
import '../../domain/entities/home_address.dart';

class SavedPlacesCubit extends Cubit<Map<SavedPlaceSlot, HomeAddress>> {
  SavedPlacesCubit(this._storage) : super(_storage.readAll());

  final SavedPlacesStorage _storage;

  HomeAddress? get(SavedPlaceSlot slot) => state[slot];

  Future<void> save(SavedPlaceSlot slot, HomeAddress addr) async {
    await _storage.save(slot, addr);
    emit({...state, slot: addr});
  }

  Future<void> clear(SavedPlaceSlot slot) async {
    await _storage.clear(slot);
    final next = {...state}..remove(slot);
    emit(next);
  }
}
