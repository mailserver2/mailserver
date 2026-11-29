load 'test_helper/bats-support/load'
load 'test_helper/bats-assert/load'

#
# dovecot
#

@test "checking dovecot: piped ham message with sieve" {
  run docker exec mailserver_sieve /bin/sh -c "grep -i 'Debug: sieve: uid=2: pipe action: piped message to program.*rspamd-pipe-ham.sh' /var/log/mail.log | wc -l"
  assert_success
  assert_output 1
}

@test "checking dovecot: piped spam message with sieve" {
  run docker exec mailserver_sieve /bin/sh -c "grep -i 'Debug: sieve: uid=1: pipe action: piped message to program.*rspamd-pipe-spam.sh' /var/log/mail.log | wc -l"
  assert_success
  assert_output 1
}

# A mailbox whose maildir is not <domain>/<localpart>/, as PostfixAdmin writes
# it with domain_path = NO (#109). Its personal scripts belong in its home,
# next to its mail, not in /var/mail/vhosts/<domain>/<localpart>/.
SIEVE_HOME=/var/mail/vhosts/sieve.home@domain.tld

@test "checking dovecot: personal sieve scripts are stored in the user's home (non-default maildir)" {
  run docker exec mariadb mysql -upostfix -ptestpasswd postfix -e "INSERT INTO mailbox (username, password, name, maildir, quota, local_part, domain, created, modified, active) SELECT 'sieve.home@domain.tld', password, 'Sieve HOME', 'sieve.home@domain.tld/', 1024000, 'sieve.home', 'domain.tld', NOW(), NOW(), 1 FROM mailbox WHERE username = 'john.doe@domain.tld'"
  assert_success
  run docker exec -i mailserver_sieve doveadm sieve put -a -u sieve.home@domain.tld filter <<'SIEVE'
require ["fileinto", "mailbox"];
fileinto :create "Filtered";
SIEVE
  assert_success
  run docker exec mailserver_sieve test -f $SIEVE_HOME/sieve/filter.sieve
  assert_success
  run docker exec mailserver_sieve readlink -f $SIEVE_HOME/.dovecot.sieve
  assert_output "$SIEVE_HOME/sieve/filter.sieve"
  run docker exec mailserver_sieve test -e /var/mail/vhosts/domain.tld/sieve.home
  assert_failure
}

@test "checking dovecot: personal sieve script in the user's home filters delivered mail (non-default maildir)" {
  docker exec mailserver_sieve /bin/sh -c "printf 'Subject: sieve home\n\nbody\n' | sendmail -f john.doe@domain.tld sieve.home@domain.tld"
  for i in $(seq 60); do
    [ "$(docker exec mailserver_sieve /bin/sh -c "ls $SIEVE_HOME/mail/.Filtered/new 2>/dev/null | wc -l")" -ge 1 ] && break
    sleep 1
  done
  run docker exec mailserver_sieve /bin/sh -c "ls $SIEVE_HOME/mail/.Filtered/new | wc -l"
  assert_output 1
}
