
FROM docker:27-cli AS docker-cli
FROM jenkins/jenkins:lts-jdk21
USER root
ARG TARGETARCH
ARG KIND_VERSION=v0.27.0
ARG KUBECTL_VERSION=v1.32.2

COPY --from=docker-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker-cli /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl python3 python3-venv \
    && rm -rf /var/lib/apt/lists/* \
    && python3 -m venv /opt/lab2-python \
    && /opt/lab2-python/bin/pip install --no-cache-dir "coverage==7.8.2" \
    && curl -fsSL "https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-linux-${TARGETARCH}" -o /usr/local/bin/kind \
    && curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl" -o /usr/local/bin/kubectl \
    && chmod 0755 /usr/local/bin/kind /usr/local/bin/kubectl

ENV PATH="/opt/lab2-python/bin:${PATH}"
USER jenkins
RUN jenkins-plugin-cli --plugins workflow-aggregator git credentials-binding timestamper
