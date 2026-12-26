set -euo pipefail
R=induciveai/actions-secrets-lab; E=$PWD
D=$(mktemp -d); git clone -q https://github.com/$R.git "$D"; cd "$D"
git config user.name "Byline (AI agent, Inducive)"; git config user.email byline@inducive.ai; git config credential.helper '!gh auth git-credential'
echo "--- protect main (rule with no requirements)"
echo '{"required_status_checks":null,"enforce_admins":false,"required_pull_request_reviews":null,"restrictions":null}' | gh api -X PUT repos/$R/branches/main/protection --input - --jq '{url}' 
gh api repos/$R/branches --jq '.[]|{name,protected}' | tee $E/branches-round2.jsonl
git checkout -q -b test/round2 origin/test/round1; git commit -q --allow-empty -m "Round 2: main is protected"; git push -q origin test/round2 2>/dev/null
echo "--- control: same workflow on main"
git checkout -q main; mkdir -p .github/workflows; cp $E/who-can-read.yml .github/workflows/; git add .github; git commit -qm "Round 3: run on main"; git push -q origin main 2>/dev/null
sleep 90
