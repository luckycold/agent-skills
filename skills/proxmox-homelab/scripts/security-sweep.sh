#!/bin/bash
# Read-only Linux intrusion sweep for lab hosts (PVE nodes, LXCs, VMs, TrueNAS, Arch).
# Usage:  ssh -T root@HOST 'bash -s' < security-sweep.sh
#         ssh -T root@NODE 'pct exec CTID -- bash -s' < security-sweep.sh
#         ssh -T root@NODE "ssh -o BatchMode=yes root@OTHER 'bash -s'" < security-sweep.sh
# Writes only two temp files in /tmp, removed at the end. See references/security-sweep.md.
export LC_ALL=C
echo "### HOST $(cat /proc/sys/kernel/hostname) $(uname -r) up $(uptime -p 2>/dev/null)"
echo "### OS $(. /etc/os-release; echo $PRETTY_NAME)"
echo "### UID0 / shells"; awk -F: '$3==0{print "uid0:",$1}' /etc/passwd; awk -F: '$7 !~ /(nologin|false|sync|shutdown|halt)$/{print $1":"$3":"$7}' /etc/passwd
echo "### PASSWORDED"; awk -F: '$2 ~ /^\$/{print $1}' /etc/shadow 2>/dev/null | tr '\n' ' '; echo; awk -F: '$2==""{print "EMPTY:",$1}' /etc/shadow 2>/dev/null
echo "### PASSWD/SHADOW MTIME"; stat -c '%y %n' /etc/passwd /etc/shadow /etc/group 2>/dev/null
echo "### SUDOERS"; grep -hvE '^\s*(#|$|Defaults)' /etc/sudoers /etc/sudoers.d/* 2>/dev/null
echo "### SSHD"; (sshd -T 2>/dev/null || /usr/sbin/sshd -T 2>/dev/null) | grep -E '^(permitrootlogin|passwordauthentication|kbdinteractiveauthentication|authorizedkeysfile|authorizedkeyscommand|port|listenaddress) '
echo "### AUTHORIZED_KEYS"
for f in /root/.ssh/authorized_keys /root/.ssh/authorized_keys2 /etc/pve/priv/authorized_keys /home/*/.ssh/authorized_keys /mnt/*/home/*/.ssh/authorized_keys; do
  [ -f "$f" ] || continue; [ -L "$f" ] && echo "  ($f -> $(readlink $f))"
  echo "-- $f (mtime $(stat -c %y "$f" | cut -c1-16))"; ssh-keygen -lf "$f" 2>/dev/null | awk '{print "  ",$2,$NF, ($3!=$NF?$3:"")}'
  grep -E '^(command|from|no-|restrict)' "$f" | cut -c1-120 | sed 's/^/  OPTS: /'
done
echo "### SSH ACCEPTED (journal 30d, by user/src/key)"
journalctl --since -30d --no-pager -u ssh -u sshd -u sshd-session 2>/dev/null | grep -E 'Accepted (publickey|password|keyboard)' | sed -E 's/.*Accepted ([a-z-]+) for ([^ ]+) from ([^ ]+) port [0-9]+ ssh2:? ?(.*)/\1 \2 \3 \4/' | awk '{print $1,$2,$3,$5}' | sort | uniq -c | sort -rn | head -25
echo "### SSH FAILED SOURCES (30d)"
journalctl --since -30d --no-pager -u ssh -u sshd -u sshd-session -u pvedaemon 2>/dev/null | grep -E 'Failed password|Invalid user|authentication failure.*rhost' | grep -oE 'from [0-9a-f.:]+|rhost=[0-9a-f.:]+' | awk '{sub(/rhost=/,"from ");print $2}' | sort | uniq -c | sort -rn | head -15
for lf in /var/log/auth.log /var/log/secure; do [ -f $lf ] && { echo "-- $lf accepted:"; grep -hE 'Accepted' $lf* 2>/dev/null | grep -oE 'for [^ ]+ from [^ ]+' | sort | uniq -c | sort -rn | head -15; }; done
echo "### LAST"; last -a -n 15 2>/dev/null | grep -v '^$'
echo "### LISTENING"; ss -tulpnH 2>/dev/null | awk '{print $1,$5,$7}' | sed -E 's/users:\(\("([^"]+)".*/\1/' | sort -u | head -60
echo "### ESTABLISHED REMOTE (non-RFC1918)"; ss -tnpH state established 2>/dev/null | awk '{print $4, $5}' | sed -E 's/users:\(\("([^"]+)".*/\1/' | grep -vE '^(127\.|\[::1\]|\[::ffff:127)' | grep -vE '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|100\.|\[fd|\[::ffff:(10|192\.168|100)\.)' | awk '{split($1,a,":"); print $1, $2}' | sed -E 's/:[0-9]+ / /' | sort | uniq -c | sort -rn | head -30
echo "### CRON"; ls -la /etc/cron.d/ 2>/dev/null | tail -n +2; for f in /var/spool/cron/crontabs/* /var/spool/cron/*; do [ -f "$f" ] && { echo "-- $f"; grep -vE '^\s*(#|$)' "$f"; }; done; grep -vE '^\s*(#|$)' /etc/crontab 2>/dev/null | grep -v run-parts
echo "### SYSTEMD UNITS in /etc (newest 15)"; find /etc/systemd/system -maxdepth 2 -type f -name '*.service' -printf '%TY-%Tm-%Td %p\n' 2>/dev/null | sort | tail -15
echo "### RUNNING SERVICES from /etc/systemd"; systemctl list-units --type=service --state=running --no-legend 2>/dev/null | awk '{print $1}' | while read u; do p=$(systemctl show -p FragmentPath --value $u); case $p in /etc/*) echo "$u -> $(systemctl show -p ExecStart --value $u | grep -oE 'path=[^ ;]+' | head -1)";; esac; done
echo "### PRELOAD"; cat /etc/ld.so.preload 2>/dev/null; grep -l LD_PRELOAD /etc/environment /etc/profile.d/* 2>/dev/null
echo "### TMP EXECUTABLES"; find /tmp /var/tmp /dev/shm -xdev -type f -perm -u+x 2>/dev/null | head -15
echo "### DELETED EXE"; ls -l /proc/*/exe 2>/dev/null | grep deleted | awk '{print $9,$NF,$(NF-1)}' | head
echo "### HIDDEN PIDS"; ps -eLo lwp= | tr -d ' ' | sort -u > /tmp/.sw_ps; ls /proc | grep -E '^[0-9]+$' | sort -u > /tmp/.sw_proc; comm -13 /tmp/.sw_ps /tmp/.sw_proc | while read p; do [ -d /proc/$p ] && echo "HIDDEN? $p $(cat /proc/$p/comm)"; done; rm -f /tmp/.sw_ps /tmp/.sw_proc
echo "### SUID outside std dirs"; find / -xdev -perm -4000 -type f 2>/dev/null | grep -vE '^/(usr/(bin|sbin|lib|libexec|lib64)|bin|sbin)/' | head
echo "### PKG INTEGRITY"
if command -v debsums >/dev/null; then debsums -s 2>&1 | grep -v '/etc/' | head -20
elif command -v dpkg >/dev/null; then dpkg --verify 2>/dev/null | grep -vE ' c /etc/|^\?\?5\?\?\?\?\?\? +c ' | grep -E '^..5' | grep -vE '/etc/|\.pyc$' | head -20
fi
echo "### HISTORY TAIL (root)"; tail -n 12 /root/.bash_history 2>/dev/null
echo "### DONE"
