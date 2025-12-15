FROM docker:dind

WORKDIR /wiki-service-dind
COPY . .

RUN chmod +x initiate.sh entrypoint.sh

# Install dependencies
RUN apk add --no-cache curl bash
RUN apk add kubectl helm

# Install k3d
RUN curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# Optional: confirm versions at build time
RUN k3d version && kubectl version --client

ENTRYPOINT ["./entrypoint.sh"]
