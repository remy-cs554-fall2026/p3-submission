# RC2-01 · Focused HTTP retry verification

Codex ran these checks on November 28, 2026 in Codex Cloud, Debian 13 Linux amd64, with Bash `5.2.37`, Python `3.12.14`, and jq `1.7`. The source was the corrected `project-3-terraform/README.md` on workbench PR #2, based on `6e613ed9c23bbf3252902175a4f4789373f6c788`. Its tested Git blob is `4fe0d72ad3e3cd8686eaa69cc2300fd2d4187f88`. The helper extracted from that README has SHA-256 `b9076c159189a103cc48d33543b05158a60c97596b01b9c79d50c9bb5d9af769`. [Walkthrough helper and callers](../README.md#1-build-deploy-and-verify-dev) · [Teardown after interruption](../README.md#recover-from-an-interrupted-walkthrough)

## Method

The focused harnesses ran from the repository root with the commands below. `<test-work-dir>` denotes the private scratch directory containing the harnesses and their logs. Each command exited `0`. No live Terraform, Docker, or HTTP service ran as part of these simulated checks.

```text
set -o pipefail
python3 <test-work-dir>/http-retry-tests.py project-3-terraform/README.md | tee <test-work-dir>/final-http-retry.log
python3 <test-work-dir>/http-counter-tests.py project-3-terraform/README.md | tee <test-work-dir>/final-http-counter.log
```

The retry harness extracted the README's `api_get`, `verify`, and two call sites, then ran them with `bash --noprofile --norc -c` and `set -e -o pipefail`. It substituted `terraform`, `curl`, and `sleep` on `PATH`. The Terraform stub checked `output -raw api_url`. The curl stub checked every argument including `--max-time 5`, returned the selected exit status, and wrote a partial JSON fragment and a diagnostic for each failed attempt. The sleep stub checked that every requested pause was one second. The harness asserted call order, exact stdout, stderr, and caller exit status. The second harness passed two JSON fixtures at a time to `jq -e -s` using the three counter predicates extracted from the README.

## Retry results

```text
Platform: Linux x86_64
GNU bash, version 5.2.37(1)-release (x86_64-pc-linux-gnu)
api_get SHA-256: b9076c159189a103cc48d33543b05158a60c97596b01b9c79d50c9bb5d9af769
PASS immediate successful response: exit=0, curl=1, sleep=0, stdout='{"service":"cs554-p3-dev","localCount":1,"redisCount":6,"redisError":null}', stderr codes=[]
PASS recover after curl 7: exit=0, curl=2, sleep=1, stdout='{"service":"cs554-p3-dev","localCount":1,"redisCount":6,"redisError":null}', stderr codes=[7]
PASS recover after curl 52: exit=0, curl=2, sleep=1, stdout='{"service":"cs554-p3-dev","localCount":1,"redisCount":6,"redisError":null}', stderr codes=[52]
PASS recover after curl 56: exit=0, curl=2, sleep=1, stdout='{"service":"cs554-p3-dev","localCount":1,"redisCount":6,"redisError":null}', stderr codes=[56]
PASS mixed failures under first=$(api_get): exit=0, curl=4, sleep=3, stdout='{"service":"cs554-p3-dev","localCount":1,"redisCount":6,"redisError":null}', stderr codes=[7, 52, 56]
PASS mixed failures under the documented jq pipeline: exit=0, curl=4, sleep=3, stdout='true\nPASS: new endpoint reaches Redis', stderr codes=[52, 56, 7]
PASS success on last attempt: exit=0, curl=6, sleep=5, stdout='{"service":"cs554-p3-dev","localCount":1,"redisCount":6,"redisError":null}', stderr codes=[7, 52, 56, 7, 52]
PASS exhaustion under first=$(api_get) preserves last status and suppresses all bodies: exit=56, curl=6, sleep=5, stdout='', stderr codes=[7, 52, 56, 7, 52, 56]
PASS HTTP error 22 is terminal and its body is suppressed: exit=22, curl=1, sleep=0, stdout='', stderr codes=[22]
PASS timeout 28 stops further retries: exit=28, curl=2, sleep=1, stdout='', stderr codes=[56, 28]
PASS Terraform output lookup failure prevents curl: exit=9, curl=0, sleep=0, stdout='', stderr codes=[]
11/11 checks passed
```

Six failures produced six curl calls, five pauses, empty stdout, and the last curl status (`56`). The strict Bash caller stopped before the next command. The documented teardown provides a path back to a clean workspace after that exit. Successful cases emitted only the final JSON body, with each failed attempt's diagnostic still visible on stderr.

## Counter assertion results

```text
dev jq predicate SHA-256: f5dc9b51d6f116203ea38cebb3a798109a68ea1805cfba895845d109743add82
test jq predicate SHA-256: 5a80e7228def0c26488db7d63fcadf57b790c493978085cd55fc2eebfb5311f5
replacement jq predicate SHA-256: 71dfe1ed1d3e10723106f863afeadec6d492632c2aaebad1ff9b7a35f46c4608
jq-1.7
PASS dev: hidden increment after a lost reply (local/Redis 1/5 -> 3/7, jq exit=0, result='true')
PASS dev: unchanged Redis count (local/Redis 1/5 -> 2/5, jq exit=1, result='false')
PASS test: hidden increment after a lost reply (local/Redis 1/1 -> 3/3, jq exit=0, result='true')
PASS test: unchanged Redis count (local/Redis 1/1 -> 2/1, jq exit=1, result='false')
PASS test: wrong Redis identity with an advanced count (local/Redis 1/1 -> 2/2, jq exit=1, result='false')
PASS replacement: one handled request on the replacement API (local/Redis 2/5 -> 1/6, jq exit=0, result='true')
PASS replacement: extra handled requests on the replacement API (local/Redis 2/5 -> 3/8, jq exit=0, result='true')
PASS replacement: Redis reset masked by extra requests (local/Redis 2/5 -> 7/7, jq exit=1, result='false')
PASS replacement: missing Redis connection (local/Redis 2/5 -> 1/6, jq exit=1, result='false')
9/9 checks passed
```

The predicates accept a hidden increment when a request reaches the API and its reply is lost. The replacement check also rejects a reset Redis counter even when subsequent requests raise it above the earlier value. The subsequent student-operated Codespaces acceptance passed all 61 recorded assertions without a curl diagnostic. No live retry was observed during that run. [Corrected student acceptance](13-student-rc2-codespaces-acceptance.md). [Platform and acceptance status](../../TEST_RESULTS.md)
