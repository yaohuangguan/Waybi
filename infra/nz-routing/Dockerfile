FROM ghcr.io/valhalla/valhalla-scripted:3.9.3@sha256:d438516425e785442562852d2f38d048478b6895bb15850491b81332f85bc4be
# An immutable, prebuilt graph. Never download or rebuild NZ on a navigation
# request or container wakeup. prepare-artifact.mjs verifies the input first.
COPY artifact/ /data/
EXPOSE 8002
ENTRYPOINT ["valhalla_service", "/data/valhalla.json", "1"]
