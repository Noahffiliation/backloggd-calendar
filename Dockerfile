FROM python:3.15.2-slim-bookworm

COPY --from=ghcr.io/astral-sh/uv:0.12.10 /uv /uvx /bin/

RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends libatomic1 && \
    rm -rf /var/lib/apt/lists/* && \
    groupadd -r appuser && \
    useradd -r -g appuser -u 1000 appuser

WORKDIR /app

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

COPY pyproject.toml uv.lock ./
RUN uv sync --no-build --locked --no-dev --no-install-project && \
    /app/.venv/bin/playwright install chromium --with-deps && \
    chown -R appuser:appuser /ms-playwright && \
    rm -rf /var/lib/apt/lists/* && \
    rm -f /bin/uv /bin/uvx && \
    pip uninstall -y pip setuptools wheel

COPY backloggd_client.py generate_ical.py google_sync.py ical_builder.py ./

RUN mkdir -p /data && chown -R appuser:appuser /data

ENV DATA_DIR=/data
ENV PATH="/app/.venv/bin:$PATH"
WORKDIR /data

USER appuser

ENV PYTHONUNBUFFERED=1

CMD ["python", "/app/generate_ical.py"]
