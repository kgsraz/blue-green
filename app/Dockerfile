FROM python:3.12-alpine AS base
WORKDIR /app
COPY app.py VERSION ./

# этап тестов: docker build --target test
FROM base AS test
COPY test_app.py ./
RUN python -m unittest -v

# рабочий образ, без тестов
FROM base
USER nobody
CMD ["python", "app.py"]
