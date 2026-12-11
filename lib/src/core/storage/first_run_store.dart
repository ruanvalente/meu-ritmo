/// Guarda só se o Onboarding já foi visto (Começar ou Pular).
/// Só um booleano local; nada de nome, idade, diagnóstico ou e-mail.
abstract class FirstRunStore {
  Future<bool> hasSeenOnboarding();

  Future<void> markOnboardingSeen();
}
