set -uo pipefail
R=induciveai/actions-secrets-lab; E=$PWD
dump(){ # run-id label
 gh api repos/$R/actions/runs/$1/jobs --jq '.jobs[]|{id,name,status,conclusion}' > $E/$2-jobs.jsonl
 : > $E/$2-results.txt
 for j in $(python3 -c 'import json,sys;[print(json.loads(l)["id"]) for l in open(sys.argv[1])]' $E/$2-jobs.jsonl); do
   n=$(gh api repos/$R/actions/jobs/$j --jq .name)
   line=$(gh api repos/$R/actions/jobs/$j/logs --allow-escape-sequences 2>/dev/null | grep -E 'RESULT (read|empty)' | grep -v 'if \[' | grep -v 'run:' | tail -1 | sed 's/^[^ ]* //')
   ann=$(gh api repos/$R/check-runs/$j/annotations --jq '[.[]|.message]|join(" | ")' 2>/dev/null)
   echo "$n :: ${line:-no result} :: $ann" >> $E/$2-results.txt
 done
 cat $E/$2-jobs.jsonl $E/$2-results.txt
}
RUN=$(gh run list -R $R -b $1 -L 1 --json databaseId --jq '.[0].databaseId'); echo "RUN $2 $RUN $(gh api repos/$R/actions/runs/$RUN --jq '[.head_branch,.status,.conclusion,.created_at]|@tsv')" | tee -a $E/runs.txt
dump $RUN $2
