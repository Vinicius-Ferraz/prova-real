import datetime
import json
import sqlite3


class Loja:
    def __init__(self, caminho):
        self.caminho = caminho
        con = self._con()
        try:
            con.executescript(
                """
                CREATE TABLE IF NOT EXISTS produtos (
                    sku TEXT PRIMARY KEY,
                    preco INTEGER NOT NULL CHECK (preco >= 0),
                    estoque INTEGER NOT NULL CHECK (estoque >= 0));
                CREATE TABLE IF NOT EXISTS cupons (
                    codigo TEXT PRIMARY KEY,
                    percentual INTEGER NOT NULL,
                    valido_ate TEXT NOT NULL);
                CREATE TABLE IF NOT EXISTS pedidos (
                    chave TEXT PRIMARY KEY,
                    sku TEXT, quantidade INTEGER,
                    status TEXT NOT NULL,
                    total INTEGER NOT NULL,
                    parcelas TEXT NOT NULL,
                    email_enviado INTEGER NOT NULL DEFAULT 0);
                """
            )
        finally:
            con.close()

    def _con(self):
        con = sqlite3.connect(self.caminho, timeout=30, isolation_level=None)
        con.execute("PRAGMA busy_timeout = 30000")
        return con

    # ---- cadastro ----
    def cadastrar_produto(self, sku, preco_centavos, estoque):
        if preco_centavos < 0 or estoque < 0:
            raise ValueError("preco e estoque nao podem ser negativos")
        con = self._con()
        try:
            con.execute(
                "INSERT INTO produtos VALUES (?,?,?) ON CONFLICT(sku) DO UPDATE "
                "SET preco=excluded.preco, estoque=excluded.estoque",
                (sku, preco_centavos, estoque),
            )
        finally:
            con.close()

    def cadastrar_cupom(self, codigo, percentual, valido_ate):
        if not isinstance(percentual, int) or not 1 <= percentual <= 100:
            raise ValueError("percentual deve ser inteiro de 1 a 100")
        if not isinstance(valido_ate, datetime.date):
            raise ValueError("valido_ate deve ser datetime.date")
        con = self._con()
        try:
            con.execute(
                "INSERT INTO cupons VALUES (?,?,?) ON CONFLICT(codigo) DO UPDATE "
                "SET percentual=excluded.percentual, valido_ate=excluded.valido_ate",
                (codigo, percentual, valido_ate.isoformat()),
            )
        finally:
            con.close()

    # ---- consultas ----
    def estoque(self, sku):
        con = self._con()
        try:
            r = con.execute("SELECT estoque FROM produtos WHERE sku=?", (sku,)).fetchone()
        finally:
            con.close()
        return r[0] if r else 0

    def emails_pendentes(self):
        con = self._con()
        try:
            rows = con.execute(
                "SELECT chave FROM pedidos WHERE status='aprovado' AND email_enviado=0 "
                "ORDER BY rowid"
            ).fetchall()
        finally:
            con.close()
        return [r[0] for r in rows]

    # ---- compra ----
    @staticmethod
    def _dividir(total, n):
        base, resto = divmod(total, n)
        return [base + 1 if i < resto else base for i in range(n)]

    @staticmethod
    def _resultado(status, total, parcelas):
        return {"status": status, "total_centavos": total, "parcelas": parcelas}

    def comprar(self, chave, sku, quantidade, cobrar, enviar_email, hoje,
                cupom=None, parcelas=1):
        if not isinstance(quantidade, int) or isinstance(quantidade, bool) or quantidade < 1:
            raise ValueError("quantidade deve ser inteiro >= 1")
        if not isinstance(parcelas, int) or isinstance(parcelas, bool) or parcelas < 1:
            raise ValueError("parcelas deve ser inteiro >= 1")

        con = self._con()
        try:
            # Fase 1: idempotencia + validacao + reserva de estoque (atomica)
            con.execute("BEGIN IMMEDIATE")
            try:
                ped = con.execute(
                    "SELECT status,total,parcelas,email_enviado FROM pedidos WHERE chave=?",
                    (chave,),
                ).fetchone()
                if ped:
                    con.execute("COMMIT")
                    status, total, plist, email_ok = ped
                    plist = json.loads(plist)
                    if status == "processando":
                        # tentativa anterior interrompida: refaz a cobranca (mesma chave)
                        return self._finalizar(con, chave, total, plist, cobrar,
                                               enviar_email, False)
                    if status == "aprovado" and not email_ok:
                        self._tentar_email(con, chave, total, enviar_email)
                    return self._resultado(status, total, plist)

                prod = con.execute("SELECT preco,estoque FROM produtos WHERE sku=?",
                                   (sku,)).fetchone()
                if not prod:
                    con.execute("ROLLBACK")
                    return self._resultado("produto_inexistente", 0, [])
                preco, est = prod

                pct = 0
                if cupom is not None:
                    c = con.execute("SELECT percentual,valido_ate FROM cupons WHERE codigo=?",
                                    (cupom,)).fetchone()
                    if not c or hoje > datetime.date.fromisoformat(c[1]):
                        con.execute("ROLLBACK")
                        return self._resultado("cupom_invalido", 0, [])
                    pct = c[0]

                if est < quantidade:
                    con.execute("ROLLBACK")
                    return self._resultado("sem_estoque", 0, [])

                subtotal = preco * quantidade
                total = subtotal - (subtotal * pct) // 100
                if parcelas > max(total, 1):
                    con.execute("ROLLBACK")
                    raise ValueError("parcelas maior que o total em centavos")
                plist = self._dividir(total, parcelas)

                con.execute("UPDATE produtos SET estoque=estoque-? WHERE sku=?",
                            (quantidade, sku))
                con.execute(
                    "INSERT INTO pedidos (chave,sku,quantidade,status,total,parcelas) "
                    "VALUES (?,?,?,'processando',?,?)",
                    (chave, sku, quantidade, total, json.dumps(plist)),
                )
                con.execute("COMMIT")
            except BaseException:
                if con.in_transaction:
                    con.execute("ROLLBACK")
                raise

            return self._finalizar(con, chave, total, plist, cobrar, enviar_email, True)
        finally:
            con.close()

    def _finalizar(self, con, chave, total, plist, cobrar, enviar_email, _novo):
        # Fase 2: cobranca fora da transacao (nao segura o banco travado).
        # Se cobrar lancar excecao, o pedido fica 'processando' com o estoque reservado;
        # repetir a chamada com a mesma chave refaz a cobranca.
        aprovado = True if total == 0 else bool(cobrar(chave, total))
        con.execute("BEGIN IMMEDIATE")
        try:
            if aprovado:
                con.execute("UPDATE pedidos SET status='aprovado' WHERE chave=?", (chave,))
            else:
                sku, qtd = con.execute("SELECT sku,quantidade FROM pedidos WHERE chave=?",
                                       (chave,)).fetchone()
                con.execute("UPDATE produtos SET estoque=estoque+? WHERE sku=?", (qtd, sku))
                con.execute("UPDATE pedidos SET status='recusado' WHERE chave=?", (chave,))
            con.execute("COMMIT")
        except BaseException:
            if con.in_transaction:
                con.execute("ROLLBACK")
            raise
        if aprovado:
            self._tentar_email(con, chave, total, enviar_email)
            return self._resultado("aprovado", total, plist)
        return self._resultado("recusado", total, plist)

    def _tentar_email(self, con, chave, total, enviar_email):
        # Falha de e-mail nao desfaz a compra: fica em emails_pendentes().
        try:
            enviar_email(chave, total)
        except Exception:
            return
        con.execute("UPDATE pedidos SET email_enviado=1 WHERE chave=?", (chave,))
