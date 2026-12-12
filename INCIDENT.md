# INCIDENT.md: linkwatch audit (seed 22)

## Fault 1: latency read as an integer

Symptom: Running `python3 -m pytest` on the untouched kit gave 6 failed and 11 passed. Each failure was `ValueError: invalid literal for int() with base 10: '12.5'` (also `'3.0'` and `'24.7'`), raised from `linkwatch.py` line 19 inside `parse_line()`.

Cause: `parse_line()` converts the latency column with `int()`. The log records latency with decimals, such as 12.5 ms, and `int()` cannot read a decimal string. Every line with a decimal latency raises an error, and `read_log()` stops at the first one, so every summary request fails.

Fix: `linkwatch.py`, `parse_line()`: `latency_ms` now uses `float(parts[3])`. No other file changed for this fault.

Prevent: Keep the decimal-latency test in `tests/test_linkwatch.py` and let CI run pytest on every push and pull request, so a change back to `int()` fails the build.
