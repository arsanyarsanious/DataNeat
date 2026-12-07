import hashlib
import uuid

from fastapi.testclient import TestClient

import app.main as main
from app.main import app


def test_local_mode_uses_persistent_local_library(tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_MODE", "true")
    monkeypatch.setenv("REQUIRE_AUTH", "false")
    monkeypatch.delenv("SUPABASE_URL", raising=False)
    monkeypatch.delenv("SUPABASE_PUBLISHABLE_KEY", raising=False)
    monkeypatch.setattr(main.store, "root", tmp_path)
    main.store.jobs.clear()
    main.store.access.clear()
    main.rate.clear()
    client = TestClient(app)

    config = client.get("/api/auth/config").json()
    assert config["local_mode"] is True
    assert config["enabled"] is False
    assert client.get("/api/auth/me").json()["email"] == "Local workspace"

    response = client.post(
        "/api/files/upload",
        files={"file": ("local.csv", b"ID,Name\n1,Alice\n", "text/csv")},
    )
    assert response.status_code == 200, response.text
    body = response.json()
    file_id = body["file_id"]
    assert body["storage"]["local_mode"] is True
    assert body["storage"]["saved"] is True

    library = client.get("/api/account/files")
    assert library.status_code == 200, library.text
    assert [item["file_id"] for item in library.json()["files"]] == [file_id]
    assert library.json()["files"][0]["saved_name"] == "local.csv"

    assert client.get(f"/api/account/files/{file_id}/status").json()["local_mode"] is True
    assert client.delete(f"/api/account/files/{file_id}").status_code == 200
    assert client.get("/api/account/files").json()["files"] == []
