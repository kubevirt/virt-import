# Build the manager binary
ARG BUILD_ARCH=amd64
FROM --platform=linux/${BUILD_ARCH} docker.io/library/golang:1.26 AS builder

ARG TARGETARCH

WORKDIR /workspace
# Copy the Go Modules manifests
COPY go.mod go.mod
COPY go.sum go.sum
COPY go.work go.work
COPY go.work.sum go.work.sum

# Copy the go source
COPY cmd/ cmd/
COPY api/ api/
COPY internal/ internal/
COPY staging/ staging/
COPY vendor/ vendor/

COPY config/ config/
COPY tools/ tools/

# Build
RUN --mount=type=cache,id="virt-import",target="/root/.cache/go-build" \
    mkdir -p bin && \
    CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH} go build -o bin/manager cmd/main.go

# Create CRD manifest, that is used by HCO
RUN --mount=type=cache,id="virt-import",target="/root/.cache/go-build" \
    GOWORK=off go -C tools tool kustomize build /workspace/config/crd > /workspace/crd.yaml

# Use distroless as minimal base image to package the manager binary
# Refer to https://github.com/GoogleContainerTools/distroless for more details
FROM --platform=linux/${TARGETARCH} gcr.io/distroless/static:nonroot

WORKDIR /
COPY --from=builder /workspace/bin/manager .
COPY --from=builder /workspace/crd.yaml crd.yaml
USER 65532:65532

ENTRYPOINT ["/manager"]
