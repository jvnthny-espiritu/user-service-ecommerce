import pytest
from fastapi.testclient import TestClient
from app.main import app
from app import database

client = TestClient(app)

@pytest.fixture(autouse=True)
def setup_db():
    database.Base.metadata.drop_all(bind=database.engine)
    database.Base.metadata.create_all(bind=database.engine)
    yield
    database.Base.metadata.drop_all(bind=database.engine)

def test_register_and_login():
    res = client.post("/register", json={"email":"johndoe@example.com", "password":"johndoe123"})
    assert res.status_code == 201
    data = res.json()
    assert data["email"] == "test@example.com"

    res2 = client.post("/login", data={"username":"johndoe@example.com","password":"johndoe123"})
    assert res2.status_code == 200
    assert "access_token" in res2.json()
