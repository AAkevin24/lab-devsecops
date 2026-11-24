import os

os.environ.setdefault("SECRET_KEY", "chave-de-teste")
os.environ.setdefault("DB_PATH", "/tmp/test-app.db")

from app import app  # noqa: E402


def test_health():
    client = app.test_client()
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.get_json() == {"status": "ok"}


def test_busca_usuario_existente():
    client = app.test_client()
    resp = client.get("/users?name=ana")
    assert resp.status_code == 200
    assert resp.get_json()[0]["name"] == "ana"


def test_sql_injection_nao_deve_vazar_todos_usuarios():
    """Este teste FALHA na versão vulnerável. Ele passa depois da correção."""
    client = app.test_client()
    resp = client.get("/users?name=' OR '1'='1")
    assert resp.status_code == 200
    assert resp.get_json() == []
