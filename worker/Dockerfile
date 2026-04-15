FROM alpine:3.20

RUN apk add --no-cache bash curl jq coreutils openssl

WORKDIR /

COPY scripts/ /scripts/
COPY run.sh /run.sh
COPY console /console

RUN chmod +x /scripts/*.sh /run.sh /console

ENTRYPOINT ["/run.sh"]
