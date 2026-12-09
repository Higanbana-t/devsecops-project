build:
	docker build -t devsecops-demo:latest .

run-local:
	uvicorn app.main:app --reload --port 8000

test:
	pytest tests/test_main.py