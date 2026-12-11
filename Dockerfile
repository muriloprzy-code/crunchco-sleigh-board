# Sleigh Board on InterSystems Supply Chain Orchestrator Community Edition.
# The app is installed at build time, and the contest dataset downloaded and loaded, so `docker compose up` needs no manual step.
ARG SCO_IMAGE=containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3
FROM ${SCO_IMAGE}

# Pinned IPM release (https://github.com/intersystems/ipm/releases). Downloaded at build time only.
ARG IPM_VERSION=0.10.11

USER irisowner
WORKDIR /home/irisowner/app
COPY --chown=irisowner:irisowner . /home/irisowner/app

RUN curl -fsSL -o /tmp/zpm.xml "https://github.com/intersystems/ipm/releases/download/v${IPM_VERSION}/zpm-${IPM_VERSION}.xml" \
 && iris start IRIS \
 && iris session IRIS -U %SYS < /home/irisowner/app/docker/install.script \
 && iris stop IRIS quietly \
 && rm -f /tmp/zpm.xml
