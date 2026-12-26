import json, subprocess, sys
from urllib.parse import quote

repo = sys.argv[1]
owner, name = repo.split("/")

def api(*args):
    return json.loads(subprocess.check_output(["gh", "api", *args]))

query = """query($o:String!,$n:String!){repository(owner:$o,name:$n){
branchProtectionRules(first:100){nodes{pattern matchingRefs{totalCount}}}}}"""
data = api("graphql", "-f", "query=" + query, "-f", "o=" + owner, "-f", "n=" + name)
classic = data["data"]["repository"]["branchProtectionRules"]["nodes"]
secrets = api(f"repos/{repo}/actions/secrets")["total_count"]
print(f"repository secrets: {secrets} (any branch a writer pushes can read them)")

for env in api(f"repos/{repo}/environments?per_page=100")["environments"]:
    policy = env["deployment_branch_policy"]
    rules = {r["type"]: r for r in env["protection_rules"]}
    if policy is None:
        who = "ANY BRANCH"
    elif policy["protected_branches"] and not classic:
        who = "ANY BRANCH (no classic rule; rulesets do not count)"
    elif policy["protected_branches"]:
        found = ", ".join(f"{r['pattern']} ({r['matchingRefs']['totalCount']} now)" for r in classic)
        who = "branches matching: " + found
    else:
        url = f"repos/{repo}/environments/{quote(env['name'], safe='')}/deployment-branch-policies?per_page=100"
        found = ", ".join(f"{p['type']} {p['name']}" for p in api(url)["branch_policies"])
        who = "only: " + (found or "nothing")
    review = rules.get("required_reviewers")
    if not review:
        gate = "no reviewer"
    elif review.get("prevent_self_review"):
        gate = "reviewer, not the person who pushed"
    else:
        gate = "reviewer, SELF-APPROVAL ALLOWED"
    bypass = "admins can bypass" if env["can_admins_bypass"] else "no admin bypass"
    print(f"{env['name']}: {who} | {gate} | {bypass}")
