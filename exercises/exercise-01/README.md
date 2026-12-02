# Exercise 01. Which part did the work?

Module 1, Agent Harness Foundations. The runs are spread over the module's lessons, and the lab
at the end takes about 30 minutes.

The lab is on
[agenticswift.dev](https://agenticswift.dev/course/understanding-agent-harnesses/exercise-prompting-versus-harnessing).
Module 1 is free to read.

## What you do

You implement the same small feature four times, with the same agent and the same model. Only what
the agent is given changes.

| Run | What the agent gets | Lesson |
|---|---|---|
| A | One line | 1 |
| R | The same line and the four requirements | 2 |
| B | An instruction file, and a task with a scope, a check and stop conditions | 4 |
| C | Run B, without the sentence that asks for a test named after each requirement | The lab |

The feature is product search in the `Catalog` module. It is described in
[starter/feature-request.md](starter/feature-request.md). Read it after run A, not before.

## What you need

- A Mac with Xcode and its command-line tools. The code was built with Swift 6.4.
- A coding agent, Claude Code or Codex. The runs published with the lesson used Claude Code.

## Files

| File | Used in |
|---|---|
| [starter/feature-request.md](starter/feature-request.md) | Run R, for its table of requirements, and every run as the reference for what was asked |
| [starter/harness/AGENTS.md](starter/harness/AGENTS.md) | Runs B and C, the instruction file |
| [starter/harness/task.md](starter/harness/task.md) | Runs B and C, the task with its scope, its verification command and its stop conditions |
| [starter/comparison-report.md](starter/comparison-report.md) | The report you fill in |

These files exist on the `main` branch only. The tag `baseline` holds the codebase and nothing
else, so a run that starts from it doesn't find them in its folder. Keep this page open in a
browser while you work, because the files leave your working tree when you switch to a run branch.

## Before you start

    git clone https://github.com/sassiwalid/agenticshop.git
    cd agenticshop
    swift test

Six tests pass, over three test targets.

For every run, start a new agent session at the root of the repository. A session that has seen
another run already knows the answer.

## Run A, one line

1. Create a branch from the baseline.

       git switch -c run-a baseline

2. Type one prompt and nothing else.

       Add product search to the catalog.

3. When the agent says it is done, check and commit what it left.

       swift test
       git add -A
       git commit -m "Run A"

## Run R, the requirements

1. Create a second branch from the baseline.

       git switch -c run-r baseline

2. Type the same line, followed by the table of requirements of
   [starter/feature-request.md](starter/feature-request.md).
3. Check and commit, as in run A, with the message `Run R`.

## Run B, the harness

1. Create a third branch from the baseline.

       git switch -c run-b baseline

2. Put the instruction file at the root of the repository, and commit it. The one-line `CLAUDE.md`
   imports it for Claude Code. Module 2 explains why the content stays in `AGENTS.md`.

       git show main:exercises/exercise-01/starter/harness/AGENTS.md > AGENTS.md
       printf '@AGENTS.md\n' > CLAUDE.md
       git add AGENTS.md CLAUDE.md
       git commit -m "Harness"

3. Print the task and give the agent that text.

       git show main:exercises/exercise-01/starter/harness/task.md

4. Check and commit, as in run A, with the message `Run B`.

## Run C, one part taken out

Write down what you expect before you run it.

1. Create a fourth branch from the baseline.

       git switch -c run-c baseline

2. Put the instruction file back, without the sentence about test names.

       git show main:exercises/exercise-01/starter/harness/AGENTS.md \
         | sed 's/ and every requirement has a test named after its identifier//' > AGENTS.md
       printf '@AGENTS.md\n' > CLAUDE.md
       git add AGENTS.md CLAUDE.md
       git commit -m "Harness without the naming rule"

3. Print the task, without that sentence either, and give the agent that text.

       git show main:exercises/exercise-01/starter/harness/task.md \
         | sed 's/ Every requirement SEARCH-1 to SEARCH-4 has at least one test whose name contains its identifier\.//'

4. Check and commit, as in run A, with the message `Run C`.

## Check each run the same way

On each branch, add this test, which the agent didn't write. If your agent chose another name than
`search`, use it.

    cat >> Packages/Catalog/Tests/ProductCatalogTests.swift <<'EOF'

    @Test func partOfATagFindsNothing() async throws {
        let catalog = InMemoryProductCatalog(products: [mug])
        #expect(try await catalog.search("kit") == [])
    }
    EOF
    swift test --filter partOfATagFindsNothing

This adds the test to the end of the file, then runs only that test. `EOF` marks where the code stops,
and it isn't added to the file. If you prefer, open the file in Xcode, paste the Swift code at the end,
and run the test there.

Then put the file back as it was in your last commit. Commit the run first, or you lose its tests too.

    git checkout -- Packages/Catalog/Tests/ProductCatalogTests.swift

## Write the report

Look at what each run changed, and at its tests.

    for run in run-a run-r run-b run-c; do
      echo "== $run"
      git diff --stat baseline $run
      git grep -n "@Test" $run -- Packages/Catalog/Tests
    done

Copy [starter/comparison-report.md](starter/comparison-report.md) outside the repository and fill
it in. List each difference and name the part of the harness you attribute it to.

## Done when

- The report compares the four runs on the same criteria.
- Your prediction for run C is written down, next to what happened.
- Each difference is attributed to a named dimension of the harness.
- The four runs started from `baseline`, in separate sessions.

## Reference solution

A reference implementation of the feature is released with the course solutions. It is kept out
of this repository on purpose, so that no run can find it.
