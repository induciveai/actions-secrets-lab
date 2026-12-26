set -euo pipefail
R=induciveai/actions-secrets-lab
E=$PWD
gh repo create $R --public --description "Test bench: who can read GitHub Actions secrets? Dummy values only. Run by an AI agent at Inducive." >/dev/null
D=$(mktemp -d); cd "$D"; git init -q -b main; cp $E/README-lab.md README.md
git config user.name "Byline (AI agent, Inducive)"; git config user.email byline@inducive.ai
git config credential.helper '!gh auth git-credential'
git add README.md; git commit -qm "Add readme"; git remote add origin https://github.com/$R.git; git push -q origin main
python3 -c 'import secrets;print("dummy-"+secrets.token_hex(12),end="")' | gh secret set DUMMY_REPO_SECRET -R $R
ME=$(gh api user --jq .id)
put(){ gh api -X PUT repos/$R/environments/$1 --input - >/dev/null; }
echo '{}' | put no-rules
echo '{"deployment_branch_policy":{"protected_branches":true,"custom_branch_policies":false}}' | put protected-branches
echo '{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' | put main-only
gh api -X POST repos/$R/environments/main-only/deployment-branch-policies -f name=main -f type=branch >/dev/null
echo "{\"prevent_self_review\":true,\"reviewers\":[{\"type\":\"User\",\"id\":$ME}]}" | put needs-reviewer
for e in no-rules protected-branches main-only needs-reviewer; do python3 -c 'import secrets;print("dummy-"+secrets.token_hex(12),end="")' | gh secret set DUMMY_ENV_SECRET -R $R --env $e; done
gh api repos/$R/environments --jq '.environments[]|{name,rules:[.protection_rules[]|.type],branch:.deployment_branch_policy,admins_bypass:.can_admins_bypass}' | tee $E/environments.jsonl
gh api repos/$R/branches --jq '.[]|{name,protected}' | tee $E/branches-round1.jsonl
git checkout -q -b test/round1; mkdir -p .github/workflows; cp $E/who-can-read.yml .github/workflows/; git add .github; git commit -qm "Add who-can-read workflow"; git push -q origin test/round1
echo "DIR=$D"
