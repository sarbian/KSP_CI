# Build image for MechJeb2 CI: the tools the build job needs, with Mono, the .NET SDK and the packages it used to install
# on every run. KSP's own libraries are not baked in: build.yml still downloads them (KSPLibs), since they are Squad's files.
FROM ubuntu:26.04

ENV DEBIAN_FRONTEND=noninteractive \
    DOTNET_NOLOGO=1 \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_ROOT=/usr/share/dotnet

# Packages are installed as root, then the job runs as the unprivileged user "runner" (uid/gid 1001, as on GitHub's
# hosted runners). Mono and the .NET SDK need libicu, which the runner image has too.
RUN apt-get update -qq \
 && apt-get install -y -qq mono-complete git curl unzip zip ca-certificates libicu-dev \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* \
 && (getent group 1001 || groupadd -g 1001 runner) \
 && (id -u 1001 >/dev/null 2>&1 || useradd -m -u 1001 -g 1001 -s /bin/bash runner)

# The .NET SDK is Microsoft's build, as actions/setup-dotnet installs it, not Ubuntu's dotnet-sdk-10.0: Ubuntu builds it
# from source, without TestHostNetFramework, so dotnet test can not run a net48 test assembly on Mono with it. The latest
# 10.0 (LTS) SDK at the time the image is built; it updates when the image is rebuilt.
RUN curl -fsSL --retry 5 --retry-all-errors -o /tmp/dotnet-install.sh https://dot.net/v1/dotnet-install.sh \
 && bash /tmp/dotnet-install.sh --channel 10.0 --install-dir "$DOTNET_ROOT" --no-path \
 && rm /tmp/dotnet-install.sh \
 && ln -s "$DOTNET_ROOT/dotnet" /usr/local/bin/dotnet \
 && ls -d "$DOTNET_ROOT"/sdk/*/TestHostNetFramework

RUN mono --version | head -1 \
 && dotnet --version

# Links the package to this repository on ghcr.io, so its Actions access settings can grant other repos pulls.
LABEL org.opencontainers.image.source="https://github.com/sarbian/KSP_CI"

USER 1001:1001
