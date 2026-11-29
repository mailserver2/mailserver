FROM mailserver2/debian-mail-overlay:1.1.1

LABEL description="Simple and full-featured mail server using Docker"

ARG DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y -q --no-install-recommends \
    postfix postfix-pgsql postfix-mysql postfix-ldap postfix-pcre libsasl2-modules \
    dovecot-core dovecot-imapd dovecot-lmtpd dovecot-pgsql dovecot-mysql dovecot-ldap dovecot-sieve dovecot-managesieved dovecot-pop3d \
    fetchmail libdbi-perl libdbd-pg-perl libdbd-mysql-perl liblockfile-simple-perl \
    clamav clamav-daemon clamdscan \
    python3-pip python3-setuptools python3-wheel python3-gpg python3-watchdog \
    rsyslog dnsutils curl unbound unbound-anchor jq rsync \
    inotify-tools \
    # To enable compression in imap
    arj bzip2 cabextract cpio file gzip nomarch pax unzip zip \
 # clamav-base 1.4.6 creates its user as a locked system account
 # (sysusers.d "u!"), which also sets it to expire on 1970-01-02. cron, like
 # su, checks the account through PAM and refuses an expired one, so the
 # hourly clamav-unofficial-sigs update is refused. Clear the expiry; the
 # password stays locked.
 && usermod -e '' clamav \
 && rm -rf /var/spool/postfix \
 && ln -s /var/mail/postfix/spool /var/spool/postfix \
 && apt-get autoremove -y \
 && apt-get clean \
 && rm -rf /tmp/* /var/lib/apt/lists/* /var/cache/debconf/*-old

EXPOSE 25 143 465 587 993 4190 11334
COPY rootfs /
RUN chmod +x /usr/local/bin/* /services/*/run /services/.s6-svscan/finish
CMD ["run.sh"]
