FROM --platform=linux/amd64 docker.elastic.co/logstash/logstash:8.6.0

RUN rm -f /usr/share/logstash/pipeline/logstash.conf  \
    && mkdir -p /usr/share/logstash/state  \
    && chown -R logstash:root /usr/share/logstash/state

# Copy pipelines
COPY pipeline/ /usr/share/logstash/pipeline/

# Copiar JDBC drivers
COPY drivers/ /usr/share/logstash/drivers/

# Optional config
COPY logstash.yml /usr/share/logstash/config/logstash.yml
