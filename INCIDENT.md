# INCIDENT.md: linkwatch audit (seed 22)

## Fault 1: latency read as an integer

Symptom: Running `python3 -m pytest` on the untouched kit gave 6 failed and 11 passed. Each failure was `ValueError: invalid literal for int() with base 10: '12.5'` (also `'3.0'` and `'24.7'`), raised from `linkwatch.py` line 19 inside `parse_line()`.

Cause: `parse_line()` converts the latency column with `int()`. The log records latency with decimals, such as 12.5 ms, and `int()` cannot read a decimal string. Every line with a decimal latency raises an error, and `read_log()` stops at the first one, so every summary request fails.

Fix: `linkwatch.py`, `parse_line()`: `latency_ms` now uses `float(parts[3])`. No other file changed for this fault.

Prevent: Keep the decimal-latency test in `tests/test_linkwatch.py` and let CI run pytest on every push and pull request, so a change back to `int()` fails the build.

## Fault 2: down devices not sorted

Symptom: After fault 1 was fixed, 3 tests still failed with assertion errors, for example `['sw-edge-07', 'sw-acc-03'] == ['sw-acc-03', 'sw-edge-07']`. The list of down devices came out in log order, not in sorted order.

Cause: `summarize()` builds the down list with a list comprehension, which keeps the order of the log file. The docstring says the list is sorted, but there is no `sorted()` call, so the order depends on how the log happens to be written.

Fix: `linkwatch.py`, `summarize()`: the comprehension is wrapped in `sorted()`, so the down devices are always listed alphabetically. No other file changed for this fault.

Prevent: When a docstring promises an order or a format, write a test that checks it, as the existing tests do. A reviewer can then check the claim against the test.

## Fault 3: LABEL uses SEED before ARG declares it

Symptom: Found by reading, because Docker is not available in this environment. Line 2 of the Dockerfile sets `LABEL org.bytown.seed=$SEED`, but `ARG SEED=22` is on line 3. The image would get an empty `org.bytown.seed` label. No test checks labels, so pytest does not catch it.

Cause: Docker makes an `ARG` value available only from the line where the `ARG` is written onward. The `LABEL` on line 2 is processed before the `ARG`, so `$SEED` expands to an empty string.

Fix: `Dockerfile`: `ARG SEED=22` is moved above the `LABEL org.bytown.seed` line. No other line changed.

Prevent: Add a step to the CI package job that runs `docker inspect` on the built image and fails if the `org.bytown.seed` label is empty.

## Fault 4: ports written as a string in compose.yaml

Symptom: Found by reading, because Docker is not available in this environment. Line 11 of `compose.yaml` reads `ports: "8822:8822"`, which is a single string. Compose expects `ports` to be a list of port mappings, so it would reject the file when it loads it.

Cause: In YAML, a list needs a dash before each entry. The value was written as a plain string, which is the wrong form for this key.

Fix: `compose.yaml`: `ports` is now a list with one entry, `"8822:8822"`. No other line changed.

Prevent: Run `docker compose config` in the CI test job. It parses the file and fails on a wrong shape before anything is built.

## Fault 5: wrong matrix key in the GitHub Actions workflow

Symptom: Found by reading `.github/workflows/ci.yml`, because GitHub Actions cannot be run here. Line 23 is `python-version: ${{ matrix.python }}`. The matrix defines `python-version` (line 16), not `python`, so the expression is empty and the Python version is not set for either matrix job.

Cause: The expression uses a key name that does not exist in the matrix. YAML accepts the typo without complaint, so the file looks valid.

Fix: `.github/workflows/ci.yml`, line 23: the expression now reads `${{ matrix.python-version }}`. No other line changed.

Prevent: Copy the key name from the matrix definition instead of retyping it, and add a step that prints `python --version`, so a wrong version shows up in the job log.

## Fault 6: no agent for any stage in the Jenkinsfile

Symptom: Found by reading the Jenkinsfile, because Jenkins is not available in this environment. Line 2 is `agent none`, but the stages Install, Test and Build image have `steps` and no `agent` of their own. Jenkins has no machine to run them on, and declarative pipelines reject a stage with no agent when the top-level agent is `none`.

Cause: `agent none` at the top level means no agent is chosen for the whole pipeline, so each stage must declare its own. None of them does, so the pipeline is invalid as written.

Fix: `Jenkinsfile`, line 2: `agent none` is changed to `agent any`. No other line changed.

Prevent: Keep one top-level agent, or declare an agent in each stage, and run Jenkins' declarative linter on the Jenkinsfile before it is merged.

## Fault 7: undefined variable app_folder in the playbook

Symptom: Found by reading `ansible/site.yml`, because Ansible is not run here. Line 14 uses `{{ app_folder }}`, but `ansible/group_vars/all.yml` defines `app_dir`, not `app_folder`. The first directory task would stop with an undefined variable error for `app_folder`.

Cause: The task uses a variable name that is not defined anywhere. The other tasks in the same file use `app_dir` correctly, so this is a typo.

Fix: `ansible/site.yml`, line 14: `{{ app_folder }}` is changed to `{{ app_dir }}`. No other line changed.

Prevent: Run `ansible-playbook --check --diff` on a test host before a real deploy. It reports undefined variables where they are used.

## Fault 8: cache_valid_time written as text in the playbook

Symptom: Found by reading `ansible/site.yml`, because Ansible is not run here. Line 10 is `cache_valid_time: one hour`. The apt module expects a number of seconds, so Ansible cannot convert the text "one hour" to a number and the first task fails, which stops the play.

Cause: A human-readable duration was written where the module expects a whole number of seconds.

Fix: `ansible/site.yml`, line 10: `cache_valid_time: 3600`, which is one hour in seconds. No other line changed.

Prevent: Put a comment with the unit beside each duration (for example `# seconds`), and check the playbook with `ansible-playbook --check` on a test host before a deploy.
