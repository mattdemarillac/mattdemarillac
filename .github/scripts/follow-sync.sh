#!/usr/bin/env bash
set -euo pipefail
ME=mattdemarillac
MAX_CHECK=40; MAX_FOLLOW=25; MAX_UNFOLLOW=25
BAD='crypto|bitcoin|\bbtc\b|\beth\b|ethereum|web3|\bnfts?\b|airdrop|defi|blockchain|forex|binance|memecoin|solana|casino|betting|passive income|giveaway|promo|seo services?|dm for'

lower() { tr 'A-Z' 'a-z' | sort -u; }
followers=$(gh api --paginate "users/$ME/followers?per_page=100" --jq '.[].login' | lower)
following=$(gh api --paginate "users/$ME/following?per_page=100" --jq '.[].login' | lower)

looks_promo() {
  { gh api "users/$1" --jq '[.name,.bio,.company,.blog,.twitter_username]|map(. // "")|join(" ")'
    gh api "users/$1/repos?sort=pushed&per_page=10" --jq '.[]|(.name+" "+(.description // ""))'
  } | grep -Ei "$BAD" >/dev/null
}
act() { # method user
  if [ "${DRY_RUN:-false}" = true ]; then echo "[dry] $1 $2"
  else gh api -X "$1" "user/following/$2" --silent && echo "$1 $2"; fi
  sleep 2
}

n=0; f=0
for u in $(comm -23 <(echo "$followers") <(echo "$following")); do
  if [ $n -ge $MAX_CHECK ] || [ $f -ge $MAX_FOLLOW ]; then break; fi
  n=$((n+1))
  if looks_promo "$u"; then echo "skip (promo) $u"; else act PUT "$u"; f=$((f+1)); fi
done

n=0
for u in $(comm -13 <(echo "$followers") <(echo "$following")); do
  if [ $n -ge $MAX_UNFOLLOW ]; then break; fi
  act DELETE "$u"; n=$((n+1))
done
