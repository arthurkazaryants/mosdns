# Timestamp of the audited source commit.
ARG SOURCE_DATE_EPOCH=1797164917

FROM golang:1.26.12-alpine@sha256:a413fa9a8bae6e26af1a4dd481cb0bad8ed842fc9570aeaf0fc92db5b760b68d AS builder
ARG SOURCE_DATE_EPOCH
ENV GOTOOLCHAIN=local CGO_ENABLED=0 GOOS=linux GOARCH=amd64

RUN --mount=type=bind,target=/src \
    --mount=type=secret,id=build_ca,target=/etc/ssl/certs/ca-certificates.crt \
    cd /src && go mod download

# Use the audited source revision without requiring Git metadata.
RUN --network=none --mount=type=bind,target=/src \
    cd /src && go mod verify \
    && GOPROXY=off go build -mod=readonly -trimpath -buildvcs=false \
        -ldflags="-s -w -X main.version=841d399" -o /out/usr/bin/mosdns . \
    && touch -d "@${SOURCE_DATE_EPOCH}" /out/usr /out/usr/bin /out/usr/bin/mosdns

FROM gcr.io/distroless/static-debian12:nonroot@sha256:52dcfbabb7457ea47c82f6e13af8c8a4a1d9f7b0145142b3ecab20f2b888411d
COPY --from=builder /out/ /
USER 65531:65532
ENTRYPOINT ["/usr/bin/mosdns"]
