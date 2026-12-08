# Build stage. It runs on the platform of the build host and cross-compiles with
# GOOS/GOARCH below. Without --platform, the arm64 image compiled under QEMU
# emulation, which took about 40 minutes on the amd64 runners.
FROM --platform=$BUILDPLATFORM golang:1.26-alpine AS build_deps

RUN apk add --no-cache git

WORKDIR /workspace

COPY go.mod .
COPY go.sum .

RUN go mod download

FROM build_deps AS build

COPY . .

ARG TARGETOS
ARG TARGETARCH
# Set by the release workflow from the tag; shows up in the User-Agent.
ARG VERSION=dev
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build -o webhook -ldflags "-w -extldflags -static -X main.Version=${VERSION}" .

# Runtime stage
FROM alpine:3.22

RUN apk add --no-cache ca-certificates \
    && adduser -D -u 1000 webhook
USER webhook

COPY --from=build /workspace/webhook /usr/local/bin/webhook

ENTRYPOINT ["webhook"]
