FROM python:3.12-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive \
    WINEPREFIX=/opt/wineprefix \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES=mscoree,mshtml= \
    PYTHONUNBUFFERED=1

# xauth es obligatorio: xvfb-run lo usa para el archivo de autorizacion,
# y se necesita tanto en build como en cada compilacion en runtime.
# WineHQ >= 10: el wine 8.0 de bookworm aborta en propsys.dll.VariantToString
# y deja winedbg colgado cuando pip calcula su cache dir.
RUN dpkg --add-architecture i386 \
    && apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg xvfb xauth cabextract unzip \
    && mkdir -pm755 /etc/apt/keyrings \
    && curl -fsSL https://dl.winehq.org/wine-builds/winehq.key \
         -o /etc/apt/keyrings/winehq-archive.key \
    && curl -fsSL https://dl.winehq.org/wine-builds/debian/dists/bookworm/winehq-bookworm.sources \
         -o /etc/apt/sources.list.d/winehq-bookworm.sources \
    && apt-get update \
    && apt-get install -y --no-install-recommends winehq-stable \
    && rm -rf /var/lib/apt/lists/*

# Python embeddable de Windows + pip + PyInstaller bajo Wine
RUN mkdir -p /opt/winpy \
    && curl -fsSL -o /tmp/py.zip https://www.python.org/ftp/python/3.12.7/python-3.12.7-embed-amd64.zip \
    && unzip -q /tmp/py.zip -d /opt/winpy && rm /tmp/py.zip \
    && sed -i 's/^#import site/import site/' /opt/winpy/python312._pth \
    && curl -fsSL -o /opt/winpy/get-pip.py https://bootstrap.pypa.io/get-pip.py

# El prefix se inicializa ANTES de cualquier wine, una sola vez.
RUN wine --version && timeout 300 xvfb-run -a wineboot -i || true

COPY agent-requirements.txt .
RUN timeout 900 xvfb-run -a wine /opt/winpy/python.exe /opt/winpy/get-pip.py && \
    timeout 1200 xvfb-run -a wine /opt/winpy/python.exe -m pip install \
      --no-warn-script-location -r agent-requirements.txt

# Verificacion temprana: si una dependencia no carga bajo Wine, se rompe aqui.
RUN timeout 180 xvfb-run -a wine /opt/winpy/python.exe -c \
    "import PyInstaller, Crypto, PIL, mss, websocket; print('deps ok')"

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

EXPOSE 10000
CMD ["sh", "-c", "exec gunicorn -w 1 --threads 48 -k gthread -b 0.0.0.0:${PORT:-8080} app:app"]
