#!/usr/bin/env python3
"""Testes do gate de prontidão do emulador Android da CI.

Rodam no job `integration-android` antes do boot do emulador e
localmente com:

    python3 -m unittest discover -s .github/scripts -p 'test_*.py' -v

Só biblioteca padrão (o `python3` do runner ubuntu basta, sem
instalar nada).
"""

import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import wait_android_ready as gate

READY_PROPERTIES = {"sys.boot_completed": "1\n", "dev.bootcomplete": "1\n"}
READY_SERVICES = {
    "package": "Service package: found\n",
    "activity": "Service activity: found\n",
}


class IsReadyTest(unittest.TestCase):
    def test_device_bootado_e_servicos_no_ar_esta_pronto(self):
        self.assertTrue(
            gate.is_ready("device\n", READY_PROPERTIES, READY_SERVICES)
        )

    def test_device_offline_nao_esta_pronto(self):
        # Regressão direta da falha da CI: o emulador some do adb
        # no meio da suíte; offline nunca conta como pronto.
        self.assertFalse(
            gate.is_ready("offline\n", READY_PROPERTIES, READY_SERVICES)
        )

    def test_boot_incompleto_nao_esta_pronto(self):
        properties = dict(READY_PROPERTIES, **{"sys.boot_completed": "\n"})
        self.assertFalse(
            gate.is_ready("device\n", properties, READY_SERVICES)
        )

    def test_servico_fora_do_ar_nao_esta_pronto(self):
        services = dict(
            READY_SERVICES, package="Service package: not found\n"
        )
        self.assertFalse(
            gate.is_ready("device\n", READY_PROPERTIES, services)
        )


class WaitUntilStableTest(unittest.TestCase):
    def run_gate(self, answers, timeout_seconds=60):
        clock = {"now": 0.0}
        probes = []

        def probe_once():
            probes.append(clock["now"])
            ready = answers[min(len(probes) - 1, len(answers) - 1)]
            return ready, "diagnóstico da última sonda"

        ready, diagnostics = gate.wait_until_stable(
            probe_once,
            timeout_seconds=timeout_seconds,
            poll_seconds=5,
            stable_probes=3,
            monotonic=lambda: clock["now"],
            sleep=lambda seconds: clock.update(now=clock["now"] + seconds),
        )
        return ready, diagnostics, probes

    def test_tres_sondas_prontas_seguidas_liberam(self):
        ready, _, probes = self.run_gate([True, True, True])
        self.assertTrue(ready)
        self.assertEqual(probes, [0.0, 5.0, 10.0])

    def test_oscilacao_zera_a_contagem(self):
        # Pronto, pronto, offline, pronto, pronto, pronto: só a
        # segunda sequência completa libera o gate.
        ready, _, probes = self.run_gate(
            [True, True, False, True, True, True]
        )
        self.assertTrue(ready)
        self.assertEqual(len(probes), 6)

    def test_prazo_estourado_falha_com_diagnostico(self):
        ready, diagnostics, probes = self.run_gate(
            [False], timeout_seconds=12
        )
        self.assertFalse(ready)
        self.assertEqual(diagnostics, "diagnóstico da última sonda")
        self.assertEqual(probes, [0.0, 5.0, 10.0, 12.0])


if __name__ == "__main__":
    unittest.main()
