#!/usr/bin/env python3
"""Testes da seleção determinística de simulador iOS da CI.

Rodam no job `integration-ios` antes do boot do simulador e
localmente com:

    python3 -m unittest discover -s .github/scripts -p 'test_*.py' -v

Só biblioteca padrão (o `python3` do runner macOS basta, sem
instalar nada).
"""

import contextlib
import io
import os
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import select_ios_simulator as selector


def device(name, udid, available=True):
    return {"name": name, "udid": udid, "isAvailable": available}


def runtime(version):
    return f"com.apple.CoreSimulator.SimRuntime.iOS-{version}"


class SelectTest(unittest.TestCase):
    def test_maior_runtime_ios_vence(self):
        devices = {
            runtime("18-5"): [device("iPhone 16", "UDID-18")],
            runtime("26-2"): [device("iPhone 15", "UDID-26")],
        }
        runtime_key, chosen = selector.select(devices)
        self.assertEqual(runtime_key, runtime("26-2"))
        self.assertEqual(chosen["udid"], "UDID-26")

    def test_runtime_compara_numeros_nao_texto(self):
        # 26.10 > 26.2 como versão, embora "26-10" < "26-2" como texto.
        devices = {
            runtime("26-2"): [device("iPhone 16", "UDID-26-2")],
            runtime("26-10"): [device("iPhone 16", "UDID-26-10")],
        }
        _, chosen = selector.select(devices)
        self.assertEqual(chosen["udid"], "UDID-26-10")

    def test_formato_antigo_de_runtime(self):
        devices = {
            "iOS 18.5": [device("iPhone 16", "UDID-ANTIGO")],
            "iOS 17.5": [device("iPhone 16", "UDID-MAIS-ANTIGO")],
        }
        runtime_key, chosen = selector.select(devices)
        self.assertEqual(runtime_key, "iOS 18.5")
        self.assertEqual(chosen["udid"], "UDID-ANTIGO")

    def test_modelo_por_lista_de_preferencia(self):
        devices = {
            runtime("26-2"): [
                device("iPhone 14", "UDID-14"),
                device("iPhone 16 Pro", "UDID-16-PRO"),
                device("iPhone 16", "UDID-16"),
                device("iPhone 15", "UDID-15"),
            ]
        }
        _, chosen = selector.select(devices)
        self.assertEqual(chosen["udid"], "UDID-16")

    def test_mesmo_modelo_desempata_por_udid(self):
        devices = {
            runtime("26-2"): [
                device("iPhone 16", "UDID-B"),
                device("iPhone 16", "UDID-A"),
            ]
        }
        _, chosen = selector.select(devices)
        self.assertEqual(chosen["udid"], "UDID-A")

    def test_modelo_fora_da_lista_cai_no_fallback_alfabetico(self):
        devices = {
            runtime("26-2"): [
                device("iPhone 17 Pro", "UDID-17-PRO"),
                device("iPhone 17", "UDID-17"),
            ]
        }
        _, chosen = selector.select(devices)
        self.assertEqual(chosen["udid"], "UDID-17")

    def test_ignora_indisponivel_nao_iphone_e_runtime_nao_ios(self):
        devices = {
            "com.apple.CoreSimulator.SimRuntime.watchOS-11-0": [
                device("iPhone 16", "UDID-WATCH")
            ],
            runtime("26-2"): [
                device("iPhone 16", "UDID-INDISPONIVEL", available=False),
                device("iPad Pro", "UDID-IPAD"),
                device("iPhone 15", "UDID-15"),
            ],
        }
        _, chosen = selector.select(devices)
        self.assertEqual(chosen["udid"], "UDID-15")

    def test_entrada_malformada_nao_quebra_a_selecao(self):
        devices = {
            runtime("26-2"): [
                "não é um dispositivo",
                {"name": "iPhone 16", "isAvailable": True},  # sem udid
                {"udid": "UDID-SEM-NOME", "isAvailable": True},
                device("iPhone 15", "UDID-15"),
            ],
            runtime("27-0"): "não é uma lista",
        }
        _, chosen = selector.select(devices)
        self.assertEqual(chosen["udid"], "UDID-15")

    def test_sem_iphone_disponivel_falha(self):
        devices = {runtime("26-2"): [device("iPad Pro", "UDID-IPAD")]}
        with self.assertRaises(SystemExit):
            selector.select(devices)


class MainTest(unittest.TestCase):
    def run_main(self, stdin_text):
        stdout = io.StringIO()
        stderr = io.StringIO()
        with mock.patch.object(sys, "stdin", io.StringIO(stdin_text)):
            with contextlib.redirect_stdout(stdout):
                with contextlib.redirect_stderr(stderr):
                    selector.main()
        return stdout.getvalue(), stderr.getvalue()

    def test_imprime_so_o_udid_no_stdout(self):
        payload = (
            '{"devices": {"com.apple.CoreSimulator.SimRuntime.iOS-26-2": '
            '[{"name": "iPhone 16", "udid": "UDID-16", '
            '"isAvailable": true}]}}'
        )
        stdout, stderr = self.run_main(payload)
        self.assertEqual(stdout, "UDID-16\n")
        self.assertIn("iPhone 16", stderr)

    def test_json_malformado_falha_fechado_sem_udid(self):
        stdout = io.StringIO()
        with mock.patch.object(sys, "stdin", io.StringIO("{isto não é json")):
            with contextlib.redirect_stdout(stdout):
                with self.assertRaises(SystemExit) as raised:
                    selector.main()
        self.assertEqual(stdout.getvalue(), "")
        self.assertIn("não é JSON válido", str(raised.exception))

    def test_json_sem_dispositivos_falha_fechado_sem_udid(self):
        for payload in ('{}', '{"devices": []}', '[]', '"texto"'):
            with self.subTest(payload=payload):
                stdout = io.StringIO()
                with mock.patch.object(sys, "stdin", io.StringIO(payload)):
                    with contextlib.redirect_stdout(stdout):
                        with self.assertRaises(SystemExit) as raised:
                            selector.main()
                self.assertEqual(stdout.getvalue(), "")
                self.assertIn(
                    "sem a lista de dispositivos", str(raised.exception)
                )


if __name__ == "__main__":
    unittest.main()
