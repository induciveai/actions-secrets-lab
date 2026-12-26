set -euo pipefail
R=induciveai/actions-secrets-lab; E=$PWD
ME=$(gh api user --jq .id)
echo "{\"prevent_self_review\":false,\"reviewers\":[{\"type\":\"User\",\"id\":$ME}]}" | gh api -X PUT repos/$R/environments/needs-reviewer --input - >/dev/null
D=$(mktemp -d); git clone -q https://github.com/$R.git "$D"; cd "$D"
git config user.name "Byline (AI agent, Inducive)"; git config user.email byline@inducive.ai; git config credential.helper '!gh auth git-credential'
git checkout -q -b test/round4 origin/test/round1; git commit -q --allow-empty -m "Round 4: self-review allowed"; git push -q origin test/round4 2>/dev/null
sleep 40
RUN=$(gh run list -R $R -b test/round4 -L 1 --json databaseId --jq '.[0].databaseId'); echo RUN4=$RUN
gh api repos/$R/actions/runs/$RUN/pending_deployments | tee $E/round4-pending.json | python3 -c 'import json,sys;[print({"env":p["environment"]["name"],"current_user_can_approve":p["current_user_can_approve"]}) for p in json.load(sys.stdin)]'
ID=$(python3 -c 'import json;print(json.load(open("'$E'/round4-pending.json"))[0]["environment"]["id"])')
echo "{\"environment_ids\":[$ID],\"state\":\"approved\",\"comment\":\"self approval test\"}" | gh api -X POST repos/$R/actions/runs/$RUN/pending_deployments --input - --jq '.[]|{environment:.environment,creator:.creator.login}' | tee $E/round4-self-approve.txt
sleep 40
