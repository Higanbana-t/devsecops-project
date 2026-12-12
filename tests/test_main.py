from datetime import datetime, timezone

from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_home_displays_status_and_version(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "test-revision")
    response = client.get("/")
    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/html")
    assert "DevSecOps CI/CD Pipeline" in response.text
    assert "HEALTHY" in response.text
    assert "test-revision" in response.text
    assert 'href="/api/health"' in response.text


def test_health_returns_expected_metadata(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "test-revision")
    monkeypatch.setenv("APP_ENV", "test")
    response = client.get("/api/health")
    assert response.status_code == 200
    assert response.headers["content-type"] == "application/json"
    payload = response.json()
    assert payload["service"] == "DevSecOps Demo App"
    assert payload["status"] == "healthy"
    assert payload["version"] == "test-revision"
    assert payload["environment"] == "test"
    assert datetime.fromisoformat(payload["timestamp"]).tzinfo == timezone.utc


def test_health_uses_default_version_and_environment(monkeypatch):
    monkeypatch.delenv("APP_VERSION", raising=False)
    monkeypatch.delenv("APP_ENV", raising=False)

    response = client.get("/api/health")
    assert response.status_code == 200
    payload = response.json()
    assert payload["version"] == "1.0.0"
    assert payload["environment"] == "production"


def test_stylesheet_is_available():
    response = client.get("/static/css/style.css")
    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/css")
    assert ".card" in response.text


def test_openapi_and_documentation_are_available():
    assert "/api/health" in client.get("/openapi.json").json()["paths"]
    for path, marker in [("/docs", "SwaggerUIBundle"), ("/redoc", "<redoc")]:
        response = client.get(path)
        assert response.status_code == 200
        assert marker in response.text


def test_unknown_route_returns_404():
    response = client.get("/api/unknown")
    assert response.status_code == 404
    assert response.json() == {"detail": "Not Found"}
