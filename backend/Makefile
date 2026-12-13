.PHONY: install run test lint docker-up docker-down logs

install:
	python3 -m venv .venv
	.venv/bin/pip install --upgrade pip
	.venv/bin/pip install -r requirements-dev.txt

run:
	.venv/bin/uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

test:
	.venv/bin/python -m pytest

lint:
	.venv/bin/ruff check app tests

docker-up:
	docker compose up --build -d

docker-down:
	docker compose down

logs:
	docker compose logs -f api
