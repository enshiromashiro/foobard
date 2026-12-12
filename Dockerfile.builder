ARG base_image
ARG max_jobs=2

FROM $base_image AS base
SHELL ["/bin/bash", "-c"]
RUN apt update && apt upgrade -y

FROM base AS depends
WORKDIR /build-foo_mpris

COPY depends.list .
RUN cat depends.list | sed -E -e 's/#.*$//' | xargs apt install -y

# LinuxからWindows向けクロスビルドをするためにはmsvcのヘッダが必要になる
# xwinはそれを取得するツール
# オプションは以下:
# - `--include-atl`   ... atlbase.hを入れるため
# さいごにキャッシュも削除してる
ENV xwin_ver=0.10.0
ENV xwin_name=xwin-${xwin_ver}-x86_64-unknown-linux-musl
ENV xwin_url=https://github.com/Jake-Shadle/xwin/releases/download/${xwin_ver}/${xwin_name}.tar.gz

RUN curl -L "$xwin_url" -o "${xwin_name}.tar.gz" \
    && tar xf "${xwin_name}.tar.gz" \
    && cp "${xwin_name}/xwin" . \
    && ./xwin --accept-license --include-atl splat --output /build-foo_mpris/msvc \
    && rm -rf .xwin-cache

ENV MSVC_PATH=/build-foo_mpris/msvc

FROM depends AS source
WORKDIR /build-foo_mpris
RUN --mount=type=bind,from=source_dir,src=.,dst=/foobard.src \
    cp -r /foobard.src /build-foo_mpris/foobard.src

COPY generate-vfsoverlay-config.py .
RUN python3 generate-vfsoverlay-config.py > clang-vfs-overlay.yaml

# stdafx.h はmsvcでビルド時に自動生成されるヘッダーファイル
# 高速化目的なので中身が空でもよいらしい
RUN mkdir stdafx-include && echo "#pragma once\n" >  stdafx-include/stdafx.h

FROM source AS builder

WORKDIR /build-foo_mpris/foobard.src
ARG max_jobs
RUN make -j "$max_jobs"

#RUN find $MSVC_PATH | grep ucrt.lib ; test 1 -eq 2

WORKDIR /build-foo_mpris/foobard.src/foo_mpris
ARG max_jobs
RUN make -j "$max_jobs" 

WORKDIR /build-foo_mpris

RUN 
RUN <<EOF
  cp /build-foo_mpris/foobard.src/build/foobard foobard.orig
  strip -s -o foobard ./foobard.orig
  cp /build-foo_mpris/foobard.src/foo_mpris/build/foo_mpris.dll foo_mpris.dll.orig
  llvm-strip -s -o foo_mpris.dll foo_mpris.dll.orig
EOF
