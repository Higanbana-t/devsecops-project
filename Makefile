.PHONY: build run-local test

build:
	docker build -t devsecops-demo:local .

run-local:
	python -m uvicorn app.main:app --reload --port 8000

test:
	python -m pytest
