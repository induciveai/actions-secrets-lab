set -euo pipefail
R=induciveai/actions-secrets-lab; E=$PWD
RID=$(gh api graphql -f query='{repository(owner:"induciveai",name:"actions-secrets-lab"){id}}' --jq .data.repository.id)
gh api graphql -f query='mutation($r:ID!){createBranchProtectionRule(input:{repositoryId:$r,pattern:"no-such-branch"}){branchProtectionRule{id pattern}}}' -f r="$RID" | tee $E/round7-rule.json
sleep 15
D=$(mktemp -d); git clone -q https://github.com/$R.git "$D"; cd "$D"
git config user.name "Byline (AI agent, Inducive)"; git config user.email byline@inducive.ai; git config credential.helper '!gh auth git-credential'
git checkout -q -b test/round7 origin/test/round1; git commit -q --allow-empty -m "Round 7: classic rule that matches no branch"; git push -q origin test/round7 2>/dev/null
git checkout -q main; git commit -q --allow-empty -m "Round 7 control: main under the same settings"; git push -q origin main 2>/dev/null
