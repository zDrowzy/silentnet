FROM python:3.12-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive \
    WINEPREFIX=/opt/wineprefix \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES=mscoree,mshtml= \
    PYTHONUNBUFFERED=1

# xauth es obligatorio: xvfb-run lo usa para el archivo de autorizacion,
# y se necesita tanto en build como en cada compilacion en runtime.
RUN apt-get update && apt-get install -y --no-install-recommends \
      wine wine64 xvfb xauth cabextract unzip curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# WORKDIR antes de cualquier COPY: las rutas relativas resuelven siempre.
WORKDIR /app

# Python embeddable de Windows + pip + PyInstaller bajo Wine
RUN mkdir -p /opt/winpy \
    && curl -fsSL -o /tmp/py.zip https://www.python.org/ftp/python/3.12.7/python-3.12.7-embed-amd64.zip \
    && unzip -q /tmp/py.zip -d /opt/winpy && rm /tmp/py.zip \
    && sed -i 's/^#import site/import site/' /opt/winpy/python312._pth \
    && curl -fsSL -o /opt/winpy/get-pip.py https://bootstrap.pypa.io/get-pip.py

# El prefix se inicializa ANTES de cualquier wine, una sola vez.
RUN xvfb-run -a wineboot -i && sleep 3

# Dependencias del agente: fuente unica, sin fallbacks silenciosos.
COPY agent-requirements.txt .
RUN xvfb-run -a wine /opt/winpy/python.exe /opt/winpy/get-pip.py && \
    xvfb-run -a wine /opt/winpy/python.exe -m pip install --no-warn-script-location \
      -r agent-requirements.txt

# Verificacion temprana: si una dependencia no carga bajo Wine, se rompe aqui.
RUN xvfb-run -a wine /opt/winpy/python.exe -c \
    "import PyInstaller, Crypto, PIL, mss, websocket; print('deps ok')"

# Servidor (pip de Linux, distinto del python bajo Wine)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

EXPOSE 10000
CMD ["sh", "-c", "exec gunicorn -w 1 --threads 48 -k gthread -b 0.0.0.0:${PORT:-8080} app:app"]
