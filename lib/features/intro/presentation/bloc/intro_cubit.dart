import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/mark_intro_seen.dart';

class IntroCubit extends Cubit<bool> {
  IntroCubit({required this.markIntroSeen}) : super(false);

  final MarkIntroSeen markIntroSeen;

  Future<void> finish() async {
    if (state) return;
    await markIntroSeen();
    emit(true);
  }
}
