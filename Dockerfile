FROM cgr.dev/chainguard/wolfi-base@sha256:349d1adbd25aa286f696c7b98fecf82e61949dffb6bc10f408958125ef678464 AS builder

RUN apk add --no-cache python-3.15-base uv libatomic libstdc++ && \
    mkdir -p /rootfs/tmp /rootfs/home/appuser /rootfs/app /rootfs/data && \
    apk add --no-cache --initdb --no-scripts \
      --root=/rootfs \
      --keys-dir=/etc/apk/keys \
      --repositories-file=/etc/apk/repositories \
      wolfi-baselayout \
      ca-certificates-bundle \
      python-3.15-base \
      libatomic \
      libstdc++ \
      alsa-lib \
      at-spi2-core \
      dbus-libs \
      font-liberation \
      fontconfig \
      glib \
      libatk-1.0 \
      libatk-bridge-2.0 \
      libdrm \
      libnspr \
      libnss \
      libudev \
      libx11 \
      libxcb \
      libxcomposite \
      libxdamage \
      libxext \
      libxfixes \
      libxi \
      libxkbcommon \
      libxrandr \
      libxrender \
      mesa-gbm \
      wayland-libs-server && \
    printf 'root:x:0:0:root:/root:/sbin/nologin\nappuser:x:1000:1000:appuser:/home/appuser:/sbin/nologin\n' > /rootfs/etc/passwd && \
    printf 'root:x:0:\nappuser:x:1000:\n' > /rootfs/etc/group && \
    chown -R 1000:1000 /rootfs/home/appuser /rootfs/data && \
    chmod 1777 /rootfs/tmp && \
    rm -rf /rootfs/etc/shadow /rootfs/etc/apk /rootfs/var/cache/apk

WORKDIR /app
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    UV_PYTHON=/usr/bin/python3.15 \
    UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy

COPY pyproject.toml uv.lock ./
RUN uv sync --no-build --locked --no-dev --no-install-project && \
    /app/.venv/bin/playwright install chromium-headless-shell

FROM scratch

COPY --from=builder /rootfs /
COPY --from=builder /app/.venv /app/.venv
COPY --from=builder /ms-playwright /ms-playwright
COPY backloggd_client.py generate_ical.py google_sync.py ical_builder.py /app/

ENV DATA_DIR=/data \
    HOME=/home/appuser \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    PATH="/app/.venv/bin:/usr/bin" \
    PYTHONUNBUFFERED=1

WORKDIR /data
USER appuser

CMD ["python", "/app/generate_ical.py"]
