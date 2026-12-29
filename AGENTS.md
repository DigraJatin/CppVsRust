# Working in CppVsRust

## Paths in Zed

- Check the open project root first. In this checkout it is `CppVsRust` (case sensitive).
- Zed file tools require the root name **once** at the start of every path, including both paths for moves. Example: `CppVsRust/day0_demo/cpp/bench`, not `day0_demo/cpp/bench`. If the checkout is renamed, use its actual root name.
- For the terminal tool set `cd` to `CppVsRust` and use paths relative to that directory in the command. Example: `mkdir -p day0_demo/cpp/bench`. Do not prepend `CppVsRust/` again inside the shell. Quote shell paths containing spaces.
- Use the existing underscore names (`day0_demo`, `day1_logger`). List the parent before creating files. Create directories before writing their contents.
- If a tool reports “outside the project”, check the root prefix, spelling and `pwd -P` before assuming a permissions issue. Do not widen sandbox permissions to fix a path typo.

## Benchmark changes

Follow `BENCHMARKING.md`. Keep commands and results in each day's directory. For Day 0, run `sh run.sh` with terminal `cd` set to `CppVsRust/day0_demo`. It checks output before timing and replaces local run artifacts; preserve raw data if needed. Never invent results or overwrite a measured snapshot without a new, clearly labeled run.
