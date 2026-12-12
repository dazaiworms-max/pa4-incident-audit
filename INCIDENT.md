#INCIDENT.md: linkwatch audit (seed 22)
##Fault 1: latency read as a whole number

Symptom: Running python3 -m pytest on the untouched kit gave 6 failed tests and 11 passed. Each failure said ValueError: invalid literal for int() with base 10: '12.5', with similar errors for other decimal values such as '3.0' and '24.7'. The error came from line 19 of linkwatch.py.

Cause: The log records latency with a decimal point, such as 12.5. The code used int() to read the number, and int() only accepts whole numbers. Every line with a decimal point crashed the program, so no summary could be made.

Fix: In linkwatch.py, the code now uses float() instead of int(), which accepts decimal numbers. No other file changed for this fault.

Prevent: Keep the test that uses a decimal latency value, and run pytest in CI on every push, so changing back to int() makes the build fail.

##Fault 2: down devices not in alphabetical order

Symptom: After fault 1 was fixed, 3 tests still failed. The list of down devices came out as ['sw-edge-07', 'sw-acc-03'], but the test expected ['sw-acc-03', 'sw-edge-07'].

Cause: The code lists down devices in the same order they appear in the log file. The description of the function says the list should be sorted, but the code never sorted it.

Fix: In linkwatch.py, the list is now sorted, so the down devices always appear in alphabetical order. No other file changed for this fault.

Prevent: When a description says the output should be in a certain order, write a test that checks it, as the existing tests do.

##Fault 3: SEED used before it is set in the Dockerfile

Symptom: Found by reading the file, because Docker isn't available here. Line 2 of the Dockerfile sets the label org.bytown.seed to $SEED, but line 3 is where SEED gets its value of 22. The label would be blank. No test checks labels, so pytest doesn't catch it.

Cause: Docker only knows a variable's value from the line where the variable is set onward. Line 2 runs before line 3, so $SEED has no value and the label ends up empty.

Fix: In the Dockerfile, the line that sets SEED now comes first, above the label. No other line changed.

Prevent: Add a step to the CI package job that runs docker inspect on the built image and fails if the org.bytown.seed label is blank.

##Fault 4: ports written as text in compose.yaml

Symptom: Found by reading the file, because Docker isn't available here. Line 11 of compose.yaml reads ports: "8822:8822". That is written as plain text, but Compose needs a list of ports, so it would reject the file.

Cause: In this file format, a list needs a dash in front of each item. The ports setting had no dash, so Compose sees text where it expects a list.

Fix: In compose.yaml, the port is now a list item with a dash in front of it: - "8822:8822". No other line changed.

Prevent: Run docker compose config in the CI test job. It checks the file's format and fails before anything is built.

##Fault 5: wrong name in the CI matrix

Symptom: Found by reading .github/workflows/ci.yml, because GitHub Actions can't run here. Line 23 uses ${{ matrix.python }}, but the matrix defines python-version on line 16. The name python doesn't exist, so the Python version comes out blank.

Cause: The workflow asks for a name that isn't defined. YAML doesn't flag the mistake, so the file looks correct.

Fix: In ci.yml, line 23 now uses ${{ matrix.python-version }}, the name that is defined. No other line changed.

Prevent: Copy the name from the matrix instead of retyping it, and add a step that prints the Python version, so a wrong version shows up in the job log.

##Fault 6: no machine set for the Jenkins stages

Symptom: Found by reading the Jenkinsfile, because Jenkins isn't available here. Line 2 says agent none, which means no machine is chosen for the pipeline as a whole. None of the stages (Install, Test, Build image) chooses a machine either, so Jenkins has nowhere to run them.

Cause: With agent none at the top, every stage has to choose its own machine. None of them did, so the pipeline isn't valid as written.

Fix: In the Jenkinsfile, line 2 now says agent any, so any available machine runs the pipeline. No other line changed.

Prevent: Keep one machine setting at the top, or set one on each stage, and run Jenkins' built-in syntax check on the Jenkinsfile before merging.

##Fault 7: wrong variable name in the playbook

Symptom: Found by reading ansible/site.yml, because Ansible isn't run here. Line 14 uses {{ app_folder }}, but the variable file defines app_dir. Ansible would stop at that task because it can't find app_folder.

Cause: The task uses a variable name that doesn't exist. The other tasks in the same file use app_dir correctly, so this is a typo.

Fix: In ansible/site.yml, line 14 now uses {{ app_dir }}. No other line changed.

Prevent: Run ansible-playbook --check --diff on a test server before a real deploy. It reports missing variables when it reaches them.

##Fault 8: cache time written as words in the playbook

Symptom: Found by reading ansible/site.yml, because Ansible isn't run here. Line 10 says cache_valid_time: one hour. The apt tool needs a number of seconds, so Ansible can't read "one hour" as a number and stops the play at that task.

Cause: A time was written as words, but the tool expects a plain number of seconds.

Fix: In ansible/site.yml, line 10 now says cache_valid_time: 3600, which is one hour in seconds. No other line changed.

Prevent: Add a comment beside each time value that gives the unit, such as # seconds, and run ansible-playbook --check on a test server before a deploy