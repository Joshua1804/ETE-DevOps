FROM jenkins/jenkins:lts-jdk17
USER root
# docker-cli talks to the host daemon via the mounted socket; nodejs/npm run tests; kubectl deploys
RUN apt-get update && apt-get install -y --no-install-recommends docker-cli nodejs npm curl ca-certificates git \
 && ARCH=$(dpkg --print-architecture) \
 && curl -fsSL -o /usr/local/bin/kubectl "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/${ARCH}/kubectl" \
 && chmod +x /usr/local/bin/kubectl && rm -rf /var/lib/apt/lists/*
USER jenkins
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false" CASC_JENKINS_CONFIG=/usr/share/jenkins/ref/casc.yaml
RUN jenkins-plugin-cli --plugins workflow-aggregator git github configuration-as-code job-dsl timestamper pipeline-stage-view
COPY casc.yaml /usr/share/jenkins/ref/casc.yaml
