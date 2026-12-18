#!/usr/bin/env python3
"""Testes do gate de prontidão do simulador iOS da CI.

Rodam no job `integration-ios` antes do boot do simulador e
localmente com:

    python3 -m unittest discover -s .github/scripts -p 'test_*.py' -v

Só biblioteca padrão (o `python3` do runner macOS basta, sem
instalar nada).
"""

import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import wait_ios_destination as gate

UDID = "12345678-1234-1234-1234-1234567890AB"
OTHER_UDID = "87654321-4321-4321-4321-BA0987654321"


def simctl_output(state="Booted", udid=UDID, available=True):
    return json.dumps(
        {
            "devices": {
                "com.apple.CoreSimulator.SimRuntime.iOS-26-2": [
                    {
                        "name": "iPhone 16",
                        "udid": udid,
                        "isAvailable": available,
                        "state": state,
                    }
                ]
            }
        }
    )


def destinations_output(available_udids=(), ineligible_udids=()):
    lines = [
        'Available destinations for the "Runner" scheme:',
        "\t{ platform:iOS, id:dvtdevice-DVTiOSDevicePlaceholder-iphoneos:placeholder, name:Any iOS Device }",
    ]
    lines += [
        f"\t{{ platform:iOS Simulator, arch:arm64, id:{udid}, "
        "OS:26.2, name:iPhone 16 }"
        for udid in available_udids
    ]
    lines.append("")
    lines.append('Ineligible destinations for the "Runner" scheme:')
    lines += [
        f"\t{{ platform:iOS Simulator, id:{udid}, OS:26.2, "
        "name:iPhone 16, error:simulator is not booted }"
        for udid in ineligible_udids
    ]
    return "\n".join(lines)


class IsReadyTest(unittest.TestCase):
    def test_udid_so_em_ineligible_nao_esta_pronto(self):
        # Regressão direta da falha da CI: bootado no simctl, mas o
        # Xcode ainda só lista o UDID como destino inelegível.
        ready = gate.is_ready(
            UDID,
            simctl_output(state="Booted"),
            destinations_output(ineligible_udids=[UDID]),
        )
        self.assertFalse(ready)

    def test_udid_em_available_e_booted_esta_pronto(self):
        ready = gate.is_ready(
            UDID,
            simctl_output(state="Booted"),
            destinations_output(
                available_udids=[OTHER_UDID, UDID],
                ineligible_udids=[OTHER_UDID],
            ),
        )
        self.assertTrue(ready)

    def test_nao_booted_nao_esta_pronto(self):
        ready = gate.is_ready(
            UDID,
            simctl_output(state="Shutdown"),
            destinations_output(available_udids=[UDID]),
        )
        self.assertFalse(ready)

    def test_udid_ausente_nao_esta_pronto(self):
        ready = gate.is_ready(
            UDID,
            simctl_output(udid=OTHER_UDID),
            destinations_output(available_udids=[OTHER_UDID]),
        )
        self.assertFalse(ready)


class WaitUntilReadyTest(unittest.TestCase):
    def test_prazo_estourado_falha_com_diagnostico(self):
        clock = {"now": 0.0}
        probes = []

        def probe_once():
            probes.append(clock["now"])
            return False, "diagnóstico da última sonda"

        ready, diagnostics = gate.wait_until_ready(
            probe_once,
            timeout_seconds=12,
            poll_seconds=5,
            monotonic=lambda: clock["now"],
            sleep=lambda seconds: clock.update(now=clock["now"] + seconds),
        )
        self.assertFalse(ready)
        self.assertEqual(diagnostics, "diagnóstico da última sonda")
        self.assertEqual(probes, [0.0, 5.0, 10.0, 12.0])


if __name__ == "__main__":
    unittest.main()
