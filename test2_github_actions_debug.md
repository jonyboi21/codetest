# DevOps Engineer — Code Test 2: GitHub Actions Debugging

## Fix the Broken CI/CD Workflow

**Estimated Time:** 30 minutes
**Difficulty:** Entry-Level

---

## Scenario

A junior developer on your team wrote a GitHub Actions workflow to lint, test, and build a Python application. The workflow has **6 bugs** that prevent it from running correctly. Your job is to find and fix all of them.

For each bug you fix, add a brief YAML comment (`# FIX: ...`) explaining what was wrong and why your change fixes it.

---

## The Broken Workflow

Save the corrected version as `.github/workflows/ci.yml`.

```yaml
name: Python CI Pipeline

on:
  push:
    branches: [main, develop]
  pull_request
    branches: [main]

jobs:
  lint:
    runs-on: ubuntu-latests
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up Python
        uses: actions/setup-python@v5
        with:
          python-version: 3.11

      - name: Install dependencies
        run: |
          python -m pip install --upgrade pip
          pip install flake8
          pip install -r requirements.txt

      - name: Run linter
        run: flake8 src/ --max-line-length=120

  test:
    runs-on: ubuntu-latest
    needs: lint
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up Python
        uses: actions/setup-python@v5
        with:
          python-version: 3.11

      - name: Install dependencies
        run: |
          python -m pip install --upgrade pip
          pip install pytest
          pip install -r requirements.txt

      - name: Run tests
        run: pytest tests/ -v
        env:
          APP_ENV: testing
          DATABASE_URL: sqlite:///test.db

  build:
    runs-on: ubuntu-latest
    needs: [lint]
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up Python
        uses: actions/setup-python@v5
        with:
          python-version: 3.11

      - name: Install dependencies
        run: |
          python -m pip install --upgrade pip
          pip install build
          pip install -r requirements.txt

      - name: Build package
        run: python -m build

      - name: Upload artifact
        uses: actions/upload-artifact@v4
        with:
          name: python-package
          path: dist/
          retention_days: 30
          if-no-files-found: error

      - name: Print summary
        run: |
          echo "Build completed successfully!"
          echo "Artifacts:"
          ls -la dist/
          echo "Git SHA: $GITHUB_SHA"
          echo "Branch: $GITHUB_REF_NAME"
```

---

## Hints

The 6 bugs fall into these categories:

1. **YAML syntax error** — The workflow won't even parse.
2. **Invalid runner label** — One job can't find a runner.
3. **Data type issue** — A value is being interpreted differently than intended.
4. **Incorrect attribute name** — A misspelled or wrong key in an action input.
5. **Logic error in job dependencies** — The build job doesn't wait for tests to pass.
6. **Missing required configuration** — A step is missing something needed for shell variable expansion.

Don't feel obligated to treat this list as an ordered mapping to the workflow — hunt through the file systematically.

---

## Evaluation Criteria

| Criteria | Weight |
|---|---|
| All 6 bugs correctly identified | 40% |
| All fixes are correct and the workflow would run | 35% |
| Clear `# FIX:` comments explaining each bug | 25% |

---

## Bonus (Optional)

- Add a `concurrency` block to cancel in-progress runs for the same branch.
- Add a job summary step using `$GITHUB_STEP_SUMMARY`.
- Add a condition so the `build` job only runs on pushes to `main` (not on PRs).

---

## Submission

Submit your corrected `.github/workflows/ci.yml` file with `# FIX:` comments inline for each change.

Good luck!
