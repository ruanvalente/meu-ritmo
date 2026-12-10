import 'package:material_ui/material_ui.dart';

import '../core/storage/first_run_store.dart';

/// Estado da primeira abertura: só se o Onboarding já foi visto.
/// Sem widget, sem BuildContext, sem rota — só estado e uma ação.
class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel(this._store, {required this._seen});

  final FirstRunStore _store;

  bool _seen;

  bool get seen => _seen;

  Future<void> markSeen() async {
    try {
      await _store.markOnboardingSeen();
    } on Exception {
      // Recuperação definida (T-04 / PLAN §7.1): a falha de escrita não
      // bloqueia a entrada — o utilizador entra na mesma nesta sessão.
      // Só a persistência fica por fazer: o store continua com false,
      // por isso o Onboarding reaparece no próximo arranque enquanto
      // o armazenamento falhar. Sem estado de erro visível (DESIGN §4.1).
    }
    _seen = true;
    notifyListeners();
  }
}
