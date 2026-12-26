set -euo pipefail
R=induciveai/actions-secrets-lab; E=$PWD
D=$(mktemp -d); git clone -q https://github.com/$R.git "$D"; cd "$D"
git config user.name "Byline (AI agent, Inducive)"; git config user.email byline@inducive.ai; git config credential.helper '!gh auth git-credential'
echo "--- remove the classic rule, protect main with a ruleset instead"
gh api -X DELETE repos/$R/branches/main/protection >/dev/null
echo '{"name":"protect-main","target":"branch","enforcement":"active","conditions":{"ref_name":{"include":["refs/heads/main"],"exclude":[]}},"rules":[{"type":"deletion"},{"type":"non_fast_forward"}]}' | gh api -X POST repos/$R/rulesets --input - --jq '{id,name,enforcement,target}' | tee $E/round5-ruleset.json
sleep 15
gh api repos/$R/branches/main --jq '{name,protected,protection}' | tee $E/branches-round5.jsonl
gh api "repos/$R/branches?protected=true" --jq '[.[].name]' | tee -a $E/branches-round5.jsonl
git checkout -q -b test/round5 origin/test/round1; git commit -q --allow-empty -m "Round 5: main protected by a ruleset only"; git push -q origin test/round5 2>/dev/null
sleep 90
