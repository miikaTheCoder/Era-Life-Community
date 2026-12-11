# Playable childhood loop

Started 2026-12-11 11:55 UTC. Stop by 13:25 UTC (90 minutes).
User goal: make ordinary EraLife play feel less empty through connected choices.
Limits: five milestones, at most three council rounds per milestone. Leave the PR
open and unmerged. Base: `233dc842298cb7b7039c9195d3266ed7a45c4892`.
Task branch: `codex/playable-childhood`. Original dirty desktop and Portrait
checkouts are preserved. Their unpublished corrections are outside this diff.

- [x] M1: Make ordinary childhood reach school, friendship and existing stories.
  Status: approved in council round 2, all three members PASS 8/10. Verified guardian-owned school entry, real classmates,
  profile friendship actions, reciprocal identities, one diary result, same-year
  story admission, and save/Continue. No fabricated friends or forced eligibility
  in the natural playtest. Round budget used: 2/3.
- [x] M2: Show actual school experiences in the yearly diary.
  Status: approved in final cumulative council, M2 round 1 of 3. The repaired natural life attends school from
  age six, but its yearly diary still says only "Another school year passed."
  Attendance and authored incidents already run in SchoolEngine and are discarded
  by the annual result producer. Carry those real results into the diary without
  rerolling events, repeating memories or claiming unanswered choices were made.

## Baseline evidence

The delegated ordinary Narrative playtest at `a4b8d0a` reached age ten using the
full catalog. Ten annual diary entries said "Another year passed." The child
had no friends and no school enrollment. School options were disabled with
"Parent / Guardian Decides", with no schooling situation offered. Newborn,
finance and parental-bond situations did exist in Pending Situations.
Evidence is copied to `build/childhood-evidence/baseline/`. Four focused
regressions passed. This is one life, not population-wide pacing evidence.
The isolated checkout was then advanced to current `origin/main` before edits.

Code inspection found that the active profile contract omitted Befriend and
Unfriend, although their existing handlers remain. The school Classmates route
uses that profile. A separate duplicate result append and stale profile cache
are included only as they affect this restored route.

## Review and handoff

M1 council round 1 is requested against `build/childhood-evidence/review-m1-r1/`.
Round 1 returned Security PASS 8/10, UI/UX PASS 8/10, Technical CHANGES_REQUESTED 6/10. No milestone is approved yet.
Council members: Security (GPT-6 Astra), UI/UX (GPT-6.1 Sol), technical
(GPT-6 Astra), each xhigh reasoning and priority service.
Implementation now includes canonical school entry during attendance, restored
friendship controls with stale-action guards, same-year story admission and a
single diary append. School plans, attendance and a bounded circle of existing
classmates now survive compact checkpoints. New adult friends are retained even
before they become story cast. Renderer lifetime corrections are reused from
committed `codex/r17-playtest` (`1bbb44d`), preserving its unrelated work.

Focused evidence: `headless-3tp9192o` (friendship and three adjacent tests),
`headless-b81nz329` (renderer and adult friendship), `headless-lol4325z` (school,
year diary and mode checkpoint). A real replay from the original age-ten save
now enters school at eleven. The extended harness initially tried navigation
behind the still-open World save screen; those failed runs remain retained.
Next: complete visible friendship and separate-process Continue, full regressions,
then freeze the first council snapshot.

The fresh `natural2` Narrative life enters school at six and reaches classmates at
eight. It then reproduces a profile with no Befriend control. `recovery7` proves
School refreshed before the background year tail enrolled the child, leaving its
visible packet stale. Both gaps are being repaired. An attempted earlier hook
had a parse error; `natural` and `recovery6` are interrupted failed attempts, not
passes. The ordinary Household age-up/save route passes in `household/`.

The final visible route passes in `recovery11/childhood-play.log`: original natural
Sabrina age ten -> real age eleven -> school -> invitations (including refusals)
-> Phoebe Telcide as reciprocal friend -> existing childhood story -> Walk home
together -> binary save. No eligibility or cast injection. Result return and Back
now preserve the fresh profile and School route. Newly surfaced Life Stories
republish the pending list; previously that list remained at zero.
Focused final regressions: `headless-4yyqw24m` (real result modal, profile Back,
friendship and navigation), `headless-dvxi0uus` (pending-list publication,
friendship, life stories and School route). `full-suite-final.log` is in progress.
Earlier `headless-d_f_djp6` had the reproduced Back regression, fixed and retested.
`full-suite-reviewed-m1.log` was interrupted by SIGTERM and is not a full pass.
A separate fresh `natural3` life stalled in annual presentation at age five;
its cause is unproven and full-lifetime/population-wide correctness is not claimed.

Final M1 verification: `headless-vi810uez`, 35/35 PASS, plus structure, map and
diff checks. `recovery11/childhood-restore.log` passes a separate-process Continue:
friendship, school plans/attendance, all retained classmate IDs/names/ages, story
choice and money. Earlier cold assertions incorrectly compared integer IDs with
JSON float IDs and rejected background additions; those failures are retained,
and the corrected test compares normalized IDs against the actual saved roster.
The current artifact is frozen for independent council review. M2 remains planned.

Round 1 ruling: REWORK REQUIRED. The technical reviewer found that servicing a
changed hot renderer could hide the active School screen, and dual enrollment
selected a nonexistent combined roster. Both are corrected in the round 2 scope.
The renderer regression first reproduced both active-screen failures, then passes
with visibility, input and navigation assertions. Installed-actor refreshes now
preserve the open surface; initial activation and actor switching keep their
existing behavior. Dual enrollment resolves both canonical roster keys and
interleaves deduplicated members under aggregate limits of twelve peers and four
teachers. Binary hydration covers overlapping rosters, both schools and teachers.

Fresh ordinary Narrative birth -> eight real years -> school -> reciprocal friend
-> existing story choice -> save passes in `natural4/childhood-narrative-family.log`. Cold
Continue passes, including another cold run after the council corrections in
`cold-r2.log`. The earlier recovery route remains independent supporting evidence.
The final full suite is running with the same project runner and isolated profiles;
completed tests are retained, and remaining independent tests run four at a time.
See `full-suite-r2.log` and `full-suite-r2-parallel.log` for the combined result.
Round 1 optional follow-ups: keyboard focus, plainer School guidance, checkpoint
actor-cap boundaries and legacy school payload coverage. These are not added to
M1. M2 remains the next selected milestone if the time budget allows it.

M1 round 2: APPROVED. Security PASS 8/10 (authority and scoped persistence),
UI/UX PASS 8/10 (connected task flow and preserved feedback/navigation), technical
PASS 8/10 (both blockers resolved with regressions). Exact diff SHA256:
`db6b426db1280a880ca4751d69dfb87965be4ee68925629a73ee8ef8caa65d46`.
Final combined suite: 35 unique passes, zero failures. M1 uses two of three rounds.
M2 now carries existing school attendance and incidents into the annual diary;
its final review will assess both milestones together. No PR or merge yet.

M2 implementation uses the existing school report and annual diary owner. It adds
copied diary lines to the attendance result, carries them through the current year
walker, deduplicates visible text, and omits only the identified generic school
fallback when concrete detail exists. Executable events and narrative memories
are not replayed. Older walkers without the field keep their fallback. Focused
school/diary regressions pass in `headless-3i5dqefm`; full regressions and a real
age-eight save -> age-nine -> save/Continue check are in progress.

M2 final regression evidence: 35/35 PASS, combining the two focused tests in
`m2-focused.log` with the remaining 33 isolated tests in `full-suite-m2-parallel.log`.
Structure, generated code map and diff checks pass. The actual age-nine journal
records "I attended Scribe School." and "A student whispered that my family name
carried weight." instead of the generic fallback. Graphical age-up and binary save
pass in `diary-m2/diary-year9.log`; all latest diary text is checked against the
rendered journal by the existing desktop harness. The screenshot remains scrolled
to the beginning of the journal, so it alone does not establish the latest text.
Separate-process Continue verification is recorded in `diary-m2/diary-cold.log`.

Final cumulative ruling: APPROVED, M1 + M2. Security (GPT-6 Astra) PASS 8/10:
existing authority and persistence boundaries preserved; school text is copied
without replaying effects. UI/UX (GPT-6.1 Sol) PASS 8/10: connected School/profile/
friend/story journey and meaningful annual feedback, with accessible-control and
wording follow-ups. Technical (GPT-6 Astra) PASS 8/10: owner reuse, deduplication,
legacy walker fallback and both prior blockers verified. All three independently
reviewed cumulative SHA256 `baf44e72845e125111c2943cae09b5811d26efcffb89f4a7a3b286572471f427`.
Only administrative status updates follow that review; production and test files
match its manifest. Both milestones are checked off. Rounds used: M1 2, M2 1;
three consultations total. No additional milestone is selected in this time box.
The final 35 regressions and real age-nine cold Continue pass. PR creation is
blocked as recorded below. After opening and reviewing the task PR, investigate
the recorded annual stall and continue R17 ordinary lifetime/succession
verification. No merge or release is authorized.

Delivery status, 13:24 UTC: BLOCKED at PR creation only. Reviewed gameplay commits
`79f8e41` and `02c1a63` are pushed to `origin/codex/playable-childhood` in
`miikaTheCoder/Era-Life-Community`. T3's project identity targets upstream
`Browleytheboi/Era-Life-Community`; its PR tool returned `Validation Failed; head
invalid` twice despite the remote branch existing at the expected commit. The
tool exposes no fork-head argument. No PR was created, no watch is active, and
nothing was merged. Next: open the reviewed branch against the intended fork's
`main`, or correct the PR tool's fork-head handling. This delivery note changes
no reviewed production or test files. The 90-minute time box is ending.
