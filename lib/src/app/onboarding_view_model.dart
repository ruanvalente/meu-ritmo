import 'package:material_ui/material_ui.dart';

import '../core/storage/first_run_store.dart';

/// Estado da primeira abertura: só se o Onboarding já foi visto.
/// Sem widget, sem BuildContext, sem rota — só estado e uma ação.
class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel(this._store, {required bool seen}) {
    _seen = seen;
  }

  final FirstRunStore _store;

  bool _seen = false;

  bool get seen => _seen;

  Future<void> markSeen() async {
    try {
      await _store.markOnboardingSeen();
      _seen = true;
    } on Exception {
      // Recuperação definida (T-04): se a escrita falhar, a flag fica
      // false em memória e o Onboarding reaparece no próximo arranque.
      // Nunca o inverso — pular sem registar perderia a primeira abertura.
      _seen = false;
    }
    notifyListeners();
  }
}
