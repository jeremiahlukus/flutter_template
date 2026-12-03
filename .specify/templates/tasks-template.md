# Tasks: NNNN · <Title>

> Working state for [`spec.md`](spec.md) and [`plan.md`](plan.md). Accurate while
> the change is in flight; not a record afterwards.

Format: `- [ ] T001 [NNNN-R1] What, and the file it touches`. Tests come before
the code they cover, so each test is seen to fail first.

## Setup

- [ ] T001 <Anything every requirement below depends on — a seam, a fake, a table>

## Per requirement

One block per requirement. Every `—` in the spec's Verification table appears
here as a test task.

- [ ] T002 [NNNN-R1] Write the failing test `<exact test name>` in `test/…`
- [ ] T003 [NNNN-R1] Implement it in `lib/…`
- [ ] T004 [NNNN-R1] Name the test in the R1 Verification row

## Close

- [ ] Update the Verification table — every requirement names a real test
- [ ] `python3 .specify/scripts/check_verification.py`
- [ ] <The gates from the constitution's Principle III — its single command if it names one>
- [ ] Mark the spec `Accepted` and update the index in `specs/README.md`
- [ ] Record anything left incomplete, plainly
