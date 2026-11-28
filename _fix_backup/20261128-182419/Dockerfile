FROM python:3.12-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive \
    WINEPREFIX=/opt/wineprefix \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES=mscoree,mshtml= \
    PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
      wine wine64 xvfb cabextract unzip curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Python embeddable de Windows + pip + PyInstaller bajo Wine
RUN mkdir -p /opt/winpy \
    && curl -fsSL -o /tmp/py.zip https://www.python.org/ftp/python/3.12.7/python-3.12.7-embed-amd64.zip \
    && unzip -q /tmp/py.zip -d /opt/winpy && rm /tmp/py.zip \
    && sed -i 's/^#import site/import site/' /opt/winpy/python312._pth \
    && curl -fsSL -o /opt/winpy/get-pip.py https://bootstrap.pypa.io/get-pip.py

RUN xvfb-run -a wine /opt/winpy/python.exe /opt/winpy/get-pip.py && \
    xvfb-run -a wine /opt/winpy/python.exe -m pip install --no-warn-script-location \
      pyinstaller pycryptodome requests pillow mss websocket-client && \
    xvfb-run -a wineboot -i && sleep 2

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

EXPOSE 8080
CMD ["gunicorn","-w","1","--threads","48","-k","gthread","-b","0.0.0.0:8080","app:app"]
