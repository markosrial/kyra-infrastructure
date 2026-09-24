FROM --platform=linux/amd64 alpine:3.22

RUN apk add --no-cache curl jq

COPY reindex.sh /usr/local/bin/reindex.sh
RUN chmod +x /usr/local/bin/reindex.sh

CMD ["tail", "-f", "/dev/null"]