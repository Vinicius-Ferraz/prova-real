"""O exemplo do vídeo: dois cliques no mesmo pedido, com um banco que demora."""
import datetime, os, tempfile, threading, time, unittest
from loja import Loja


class TestDoisCliques(unittest.TestCase):

    def test_dois_cliques_cobram_uma_vez_so(self):
        # DADO: um produto na loja e um banco que leva 1 segundo
        pasta = tempfile.mkdtemp()
        arquivo = os.path.join(pasta, "loja.db")
        Loja(arquivo).cadastrar_produto("camiseta", 5000, estoque=10)
        cobrancas = []

        def banco_lento(pedido, valor):
            cobrancas.append(valor)
            time.sleep(1)
            return True

        # QUANDO: a mesma pessoa clica duas vezes em "comprar"
        def clicar():
            Loja(arquivo).comprar("pedido-1", "camiseta", 1, banco_lento,
                                  lambda *_: None, datetime.date(2026, 12, 16))

        cliques = [threading.Thread(target=clicar) for _ in range(2)]
        for c in cliques: c.start()
        for c in cliques: c.join()

        # ENTÃO: uma cobrança só
        self.assertEqual(len(cobrancas), 1)


if __name__ == "__main__":
    unittest.main()
