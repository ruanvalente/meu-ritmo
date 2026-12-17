/// Apagar os dados guardados no banco local (RF-MR09-10): textos
/// importados e blocos, progresso (prontos resetados), sessões e
/// respostas, numa transação só. Nome e preferências vivem fora do
/// banco e são apagados em seguida por quem coordena a tela; a
/// operação inteira é idempotente para poder tentar de novo.
abstract class ProgressDataEraser {
  Future<void> eraseProgressData();
}
