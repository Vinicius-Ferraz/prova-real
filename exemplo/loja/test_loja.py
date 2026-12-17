import datetime
import os
import tempfile
import threading
import unittest

from loja import Loja

HOJE = datetime.date(2026, 12, 16)


class Base(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.db = os.path.join(self.dir.name, "loja.db")
        self.loja = Loja(self.db)
        self.loja.cadastrar_produto("A", 1000, 5)
        self.cobrancas = []
        self.emails = []

    def tearDown(self):
        self.dir.cleanup()

    def cobrar_ok(self, chave, total):
        self.cobrancas.append((chave, total))
        return True

    def cobrar_nao(self, chave, total):
        self.cobrancas.append((chave, total))
        return False

    def email_ok(self, chave, total):
        self.emails.append((chave, total))

    def email_falha(self, chave, total):
        raise RuntimeError("smtp fora")

    def comprar(self, chave="k1", sku="A", q=1, cobrar=None, email=None, **kw):
        return self.loja.comprar(chave, sku, q, cobrar or self.cobrar_ok,
                                 email or self.email_ok, kw.pop("hoje", HOJE), **kw)


class TestCompra(Base):
    def test_compra_simples(self):
        r = self.comprar(q=2)
        self.assertEqual(r, {"status": "aprovado", "total_centavos": 2000, "parcelas": [2000]})
        self.assertEqual(self.loja.estoque("A"), 3)
        self.assertEqual(self.cobrancas, [("k1", 2000)])
        self.assertEqual(self.emails, [("k1", 2000)])
        self.assertEqual(self.loja.emails_pendentes(), [])

    def test_persiste_em_arquivo(self):
        self.comprar()
        self.assertEqual(Loja(self.db).estoque("A"), 4)

    def test_sem_estoque(self):
        r = self.comprar(q=6)
        self.assertEqual(r["status"], "sem_estoque")
        self.assertEqual(self.loja.estoque("A"), 5)
        self.assertEqual(self.cobrancas, [])

    def test_vende_exatamente_o_estoque(self):
        self.assertEqual(self.comprar(q=5)["status"], "aprovado")
        self.assertEqual(self.loja.estoque("A"), 0)
        self.assertEqual(self.comprar("k2")["status"], "sem_estoque")

    def test_produto_inexistente(self):
        self.assertEqual(self.comprar(sku="X")["status"], "produto_inexistente")
        self.assertEqual(self.cobrancas, [])

    def test_quantidade_e_parcelas_invalidas(self):
        for q in (0, -1, 1.5, True):
            with self.assertRaises(ValueError):
                self.comprar(q=q)
        for p in (0, -2, 1.5):
            with self.assertRaises(ValueError):
                self.comprar(parcelas=p)
        self.assertEqual(self.loja.estoque("A"), 5)
        self.assertEqual(self.cobrancas, [])

    def test_parcelas_maior_que_centavos(self):
        self.loja.cadastrar_produto("B", 2, 5)
        with self.assertRaises(ValueError):
            self.comprar(sku="B", parcelas=3)
        self.assertEqual(self.loja.estoque("B"), 5)


class TestPagamento(Base):
    def test_recusado_devolve_estoque(self):
        r = self.comprar(q=2, cobrar=self.cobrar_nao)
        self.assertEqual(r["status"], "recusado")
        self.assertEqual(self.loja.estoque("A"), 5)
        self.assertEqual(self.emails, [])
        self.assertEqual(self.loja.emails_pendentes(), [])

    def test_cobrar_com_excecao_nao_perde_estoque_ao_repetir(self):
        def explode(c, t):
            raise ConnectionError("gateway")
        with self.assertRaises(ConnectionError):
            self.comprar(cobrar=explode)
        # retry com mesma chave refaz a cobranca e conclui
        r = self.comprar()
        self.assertEqual(r["status"], "aprovado")
        self.assertEqual(self.loja.estoque("A"), 4)


class TestEmail(Base):
    def test_falha_de_email_mantem_compra_e_fica_pendente(self):
        r = self.comprar(email=self.email_falha)
        self.assertEqual(r["status"], "aprovado")
        self.assertEqual(self.loja.estoque("A"), 4)
        self.assertEqual(self.loja.emails_pendentes(), ["k1"])

    def test_retry_reenvia_email_sem_cobrar_de_novo(self):
        self.comprar(email=self.email_falha)
        r = self.comprar()
        self.assertEqual(r["status"], "aprovado")
        self.assertEqual(len(self.cobrancas), 1)
        self.assertEqual(self.emails, [("k1", 1000)])
        self.assertEqual(self.loja.emails_pendentes(), [])
        self.assertEqual(self.loja.estoque("A"), 4)

    def test_so_pedidos_com_email_falho_sao_pendentes(self):
        self.comprar("k1")
        self.comprar("k2", email=self.email_falha)
        self.comprar("k3", cobrar=self.cobrar_nao, email=self.email_falha)
        self.assertEqual(self.loja.emails_pendentes(), ["k2"])


class TestIdempotencia(Base):
    def test_mesma_chave_nao_cobra_nem_baixa_estoque_duas_vezes(self):
        r1 = self.comprar(q=2)
        r2 = self.comprar(q=2)
        self.assertEqual(r1, r2)
        self.assertEqual(len(self.cobrancas), 1)
        self.assertEqual(len(self.emails), 1)
        self.assertEqual(self.loja.estoque("A"), 3)

    def test_mesma_chave_apos_reabrir_banco(self):
        self.comprar()
        r = Loja(self.db).comprar("k1", "A", 1, self.cobrar_ok, self.email_ok, HOJE)
        self.assertEqual(r["status"], "aprovado")
        self.assertEqual(len(self.cobrancas), 1)
        self.assertEqual(self.loja.estoque("A"), 4)

    def test_concorrencia_mesma_chave(self):
        res = []
        def run():
            res.append(Loja(self.db).comprar("kc", "A", 1, self.cobrar_ok,
                                             self.email_ok, HOJE))
        ts = [threading.Thread(target=run) for _ in range(8)]
        [t.start() for t in ts]
        [t.join() for t in ts]
        self.assertEqual(len(res), 8)
        self.assertEqual(len(self.cobrancas), 1)
        self.assertEqual(self.loja.estoque("A"), 4)

    def test_concorrencia_nao_vende_alem_do_estoque(self):
        self.loja.cadastrar_produto("C", 100, 3)
        res = []
        def run(i):
            res.append(Loja(self.db).comprar(f"c{i}", "C", 1, self.cobrar_ok,
                                             self.email_ok, HOJE)["status"])
        ts = [threading.Thread(target=run, args=(i,)) for i in range(10)]
        [t.start() for t in ts]
        [t.join() for t in ts]
        self.assertEqual(res.count("aprovado"), 3)
        self.assertEqual(res.count("sem_estoque"), 7)
        self.assertEqual(self.loja.estoque("C"), 0)


class TestCupom(Base):
    def setUp(self):
        super().setUp()
        self.loja.cadastrar_cupom("DEZ", 10, datetime.date(2026, 12, 16))

    def test_desconto(self):
        r = self.comprar(q=2, cupom="DEZ")
        self.assertEqual(r["total_centavos"], 1800)
        self.assertEqual(self.cobrancas, [("k1", 1800)])

    def test_valido_no_ultimo_dia(self):
        self.assertEqual(self.comprar(cupom="DEZ", hoje=datetime.date(2026, 12, 16))["status"],
                         "aprovado")

    def test_expirado(self):
        r = self.comprar(cupom="DEZ", hoje=datetime.date(2026, 12, 17))
        self.assertEqual(r["status"], "cupom_invalido")
        self.assertEqual(self.loja.estoque("A"), 5)
        self.assertEqual(self.cobrancas, [])

    def test_inexistente(self):
        self.assertEqual(self.comprar(cupom="NAO")["status"], "cupom_invalido")

    def test_arredondamento_do_desconto_favorece_a_loja(self):
        self.loja.cadastrar_produto("D", 999, 5)
        self.loja.cadastrar_cupom("T", 33, datetime.date(2027, 1, 1))
        # desconto = 999*33//100 = 329 -> total 670
        self.assertEqual(self.comprar(sku="D", cupom="T")["total_centavos"], 670)

    def test_cem_por_cento_nao_cobra(self):
        self.loja.cadastrar_cupom("FREE", 100, datetime.date(2027, 1, 1))
        r = self.comprar(cupom="FREE")
        self.assertEqual(r, {"status": "aprovado", "total_centavos": 0, "parcelas": [0]})
        self.assertEqual(self.cobrancas, [])
        self.assertEqual(self.loja.estoque("A"), 4)

    def test_validacao_cadastro(self):
        for p in (0, 101, -5, 10.5, "10"):
            with self.assertRaises(ValueError):
                self.loja.cadastrar_cupom("X", p, datetime.date(2027, 1, 1))
        with self.assertRaises(ValueError):
            self.loja.cadastrar_cupom("X", 10, "2027-01-01")


class TestParcelas(Base):
    def test_divisao_exata(self):
        self.assertEqual(self.comprar(parcelas=4)["parcelas"], [250] * 4)

    def test_resto_vai_para_as_primeiras_e_soma_bate(self):
        self.loja.cadastrar_produto("E", 1000, 5)
        r = self.comprar(sku="E", parcelas=3)
        self.assertEqual(r["parcelas"], [334, 333, 333])
        self.assertEqual(sum(r["parcelas"]), r["total_centavos"])

    def test_parcelas_com_cupom(self):
        self.loja.cadastrar_cupom("T", 33, datetime.date(2027, 1, 1))
        r = self.comprar(q=1, cupom="T", parcelas=3)  # total 670
        self.assertEqual(r["parcelas"], [224, 223, 223])
        self.assertEqual(sum(r["parcelas"]), 670)

    def test_parcelas_preservadas_na_repeticao(self):
        r1 = self.comprar(parcelas=3)
        r2 = self.comprar(parcelas=3)
        self.assertEqual(r1, r2)


if __name__ == "__main__":
    unittest.main()
