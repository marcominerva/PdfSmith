FROM mcr.microsoft.com/dotnet/sdk:11.0-resolute AS build
WORKDIR /src
COPY Directory.Build.props global.json ./
COPY src/ ./src/
RUN dotnet publish src/PdfSmith/PdfSmith.csproj --configuration Release --runtime linux-x64 --no-self-contained --output /out

FROM mcr.microsoft.com/dotnet/aspnet:11.0-resolute AS chromium
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/playwright-browsers
COPY --from=build /out/.playwright/ /driver/

# APT is only used in this stage: the bundled Node needs libatomic to download Chromium.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl libatomic1 xkb-data \
    && PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=1 /driver/node/linux-x64/node /driver/package/cli.js install --only-shell chromium \
    && chmod -R a+rX "$PLAYWRIGHT_BROWSERS_PATH"

RUN curl -fsSL -o /tmp/chisel.tar.gz https://github.com/canonical/chisel/releases/download/v1.5.0/chisel_v1.5.0_linux_amd64.tar.gz \
    && echo 'f8ba3f3d04165b50d91aae7eb3bcaca2a714f1877d2af005989617937cf2e375ab30d4a50b1308263e61a61ecb79de5c  /tmp/chisel.tar.gz' | sha384sum -c - \
    && tar -xzf /tmp/chisel.tar.gz -C /usr/local/bin chisel \
    && mkdir -p /browser-root \
    && chisel cut --release ubuntu-26.04 --ignore=unstable --root /browser-root \
        libatomic1_libs libasound2t64_libs libatk-bridge2.0-0t64_libs libatk1.0-0t64_libs \
        libatspi2.0-0t64_libs libcairo2_libs libcups2t64_libs libdbus-1-3_libs libdrm2_libs \
        libfontconfig1_libs libfreetype6_libs libgbm1_libs libglib2.0-0t64_libs libnspr4_libs \
        libnss3_libs libpango-1.0-0_libs libpangocairo-1.0-0_libs libx11-6_libs libxcb1_libs \
        libxcomposite1_libs libxdamage1_libs libxext6_libs libxfixes3_libs libxkbcommon0_libs libxrandr2_libs \
        fonts-freefont-ttf_fonts fonts-ipafont-gothic_fonts fonts-liberation_fonts \
        fonts-noto-color-emoji_fonts fonts-tlwg-loma-otf_fonts fonts-unifont_fonts \
        fonts-wqy-zenhei_fonts fonts-wqy-zenhei_config \
    && xkb_dir="$(dpkg-query --listfiles xkb-data | sed -n 's|/rules/evdev$||p')" \
    && test -d "$xkb_dir" \
    && cp -a --parents "$xkb_dir" /usr/share/doc/xkb-data/copyright /browser-root

FROM mcr.microsoft.com/dotnet/aspnet:11.0-resolute-chiseled-extra AS final
WORKDIR /app
ENV ASPNETCORE_HTTP_PORTS=8080 \
    PLAYWRIGHT_BROWSERS_PATH=/opt/playwright-browsers \
    Playwright__UsePreinstalledBrowser=true
COPY --from=chromium /browser-root/ /
COPY --from=chromium /opt/playwright-browsers/ /opt/playwright-browsers/
COPY --from=build /out/ ./

EXPOSE 8080
USER ${APP_UID}
ENTRYPOINT ["dotnet", "PdfSmith.dll"]