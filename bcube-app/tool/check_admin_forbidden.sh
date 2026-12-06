#!/usr/bin/env zsh
# Checks that a plain USER token gets 403 on every admin call the app makes, against a running
# local stack (default: the web frontend's proxy on :4200). Registers a throwaway account,
# tries each call (including promoting itself to admin), then deletes the account again.
# Prints only status codes; the token never leaves this process.
#
#   tool/check_admin_forbidden.sh [base-url]
set -u
B=${1:-http://localhost:4200}
STAMP=$(date +%s)
EMAIL="forbidden-$STAMP@bcube.test"
PASSWORD="Check-$STAMP-pass"

json() { python3 -c "import sys,json; d=json.load(sys.stdin).get('data') or {}; print($1)"; }

curl -s -o /dev/null -X POST "$B/api/auth/register" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\",\"firstName\":\"Fritz\",\"lastName\":\"Forbidden\",\"phone\":\"+43 660 9$((STAMP % 1000000))\"}"
T=$(curl -s -X POST "$B/api/auth/login" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" | json "d.get('token') or ''")
[[ -z "$T" ]] && { echo "Could not register and sign in at $B"; exit 2; }
# The account's id is a claim in the token.
ID=$(print -r -- "$T" | python3 -c "import sys,json,base64; p=sys.stdin.read().strip().split('.')[1]; c=json.loads(base64.urlsafe_b64decode(p+'='*(-len(p)%4))); print(c.get('id') or c.get('userId') or '')")
[[ -z "$ID" ]] && { echo "No user id in the token"; exit 2; }

failed=0
call() {
  local code=$(curl -s -o /dev/null -w '%{http_code}' -X "$1" "$B$2" -H "Authorization: Bearer $T" \
    -H 'Content-Type: application/json' ${3:+-d "$3"})
  local verdict=ok; [[ "$code" == 403 ]] || { verdict=FAIL; failed=1; }
  printf '%-4s %-6s %-50s %s\n' "$verdict" "$1" "$2" "$code"
}
STUDIO='{"smartlockId":1,"street":"x","plz":1010,"city":"Wien","country":"AT","name":"x","description":"x","hourlyRateCents":1}'

call GET    /api/admin/users
call GET    /api/admin/users/filters
call PUT    /api/admin/users/$ID "{\"id\":$ID,\"email\":\"$EMAIL\",\"firstName\":\"F\",\"lastName\":\"F\",\"phone\":\"+43 660 1\",\"isAdmin\":true}"
call DELETE /api/admin/users/999999
call GET    "/api/bookings?page=0&size=1"
call DELETE /api/bookings/studio/999999
call GET    /api/admin/payments/vouchers
call POST   /api/admin/payments/vouchers '{"code":"FORBIDDEN","name":"x","discountType":"PERCENTAGE","discountPercentage":100,"maxRedemptionsPerUser":1,"requiresCardVerification":false}'
call PATCH  /api/admin/payments/vouchers/999999/deactivate
call POST   /api/admin/studios "$STUDIO"
call PUT    /api/admin/studios/999999 "$STUDIO"
call DELETE /api/admin/studios/999999
call GET    /api/payments/user/$((ID + 1))
call POST   /api/payments/1/refund '{"refundPercentage":100}'
call GET    /api/admin/studios/page

curl -s -o /dev/null -X DELETE "$B/api/users/me" -H "Authorization: Bearer $T"
(( failed )) && { echo "Some admin calls were allowed for a USER token."; exit 1; }
echo "All admin calls refused (403) for a USER token."
