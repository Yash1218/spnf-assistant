#!/usr/bin/env bash
# Run once with sudo after checking the local backend. Never edits another site.
set -Eeuo pipefail
if [[ $EUID -ne 0 ]]; then
  echo "Run: sudo bash /home/deploy/spnf-assistant/deploy/activate-nginx.sh" >&2
  exit 1
fi
source_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
available=/etc/nginx/sites-available/spnf.dhanwardhan.tech
enabled=/etc/nginx/sites-enabled/spnf.dhanwardhan.tech
if [[ -e "$available" || -L "$available" || -e "$enabled" || -L "$enabled" ]]; then
  echo "An SPNF Nginx entry already exists. Refusing to overwrite it." >&2
  exit 1
fi
test -r /etc/letsencrypt/live/dhanwardhan.tech/fullchain.pem
test -r /etc/letsencrypt/live/dhanwardhan.tech/privkey.pem
curl --fail --silent --max-time 10 http://127.0.0.1:3100/api/health >/dev/null
nginx -t

installed=0
linked=0
rollback() {
  echo "Activation failed; removing only the new SPNF site." >&2
  if [[ $linked == 1 ]]; then rm -- "$enabled"; fi
  if [[ $installed == 1 ]]; then rm -- "$available"; fi
  if nginx -t; then systemctl reload nginx; fi
}
trap rollback ERR
install -o root -g root -m 644 "$source_dir/spnf.dhanwardhan.tech.conf" "$available"
installed=1
ln -s -- "$available" "$enabled"
linked=1
nginx -t
systemctl reload nginx
echo "Nginx activated. Checking HTTPS through the new exact hostname:"
# Reload signals the master; it does not wait for the new workers to accept
# connections. Old workers can briefly return the wildcard site's 404.
ready=0
for attempt in {1..10}; do
  if response=$(curl --fail --silent --max-time 3 --resolve spnf.dhanwardhan.tech:443:127.0.0.1 https://spnf.dhanwardhan.tech/api/health); then
    if printf '%s' "$response" | node -e 'let s="";process.stdin.on("data",d=>s+=d);process.stdin.on("end",()=>{try{const h=JSON.parse(s);process.exit(h.ok===true && typeof h.eligibleArticles==="number" && h.draftMode===false ? 0 : 1)}catch{process.exit(1)}})'; then
      printf '%s\n' "$response"
      ready=1
      break
    fi
  fi
  echo "Waiting for SPNF HTTPS routing ($attempt/10)..."
  sleep 1
done
if [[ $ready != 1 ]]; then
  echo "SPNF HTTPS did not become healthy after the reload." >&2
  false # Trigger the rollback rather than leaving an unverified site enabled.
fi
trap - ERR
