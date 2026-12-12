/// Guarda só se o Onboarding já foi visto (Começar ou Pular).
/// Só um booleano local; o nome opcional da saudação tem store próprio.
abstract class FirstRunStore {
  Future<bool> hasSeenOnboarding();

  Future<void> markOnboardingSeen();
}
