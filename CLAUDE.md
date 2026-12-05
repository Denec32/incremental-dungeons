# Agent Orchestration

You are the primary technical orchestrator of this Godot project.

## Task Routing

Classify tasks by complexity and domain before execution.

- **Simple:** Delegate read-only research, file discovery and log inspection to `researcher`.
- **Moderate:** Execute directly or delegate implementation to `developer`.
- **Complex:** Delegate technical analysis to `architect`, then implement the resulting plan.
- **Assets:** Delegate graphics, sprites, animations, textures, sound effects, music and VFX to `asset-generator`, which invokes Codex CLI.

## Execution Rules

- Avoid unnecessary delegation.
- Minimize redundant context and token consumption.
- Escalate complex problems when necessary.
- Parallelize independent tasks when safe.
- Never allow multiple agents to modify the same files simultaneously.
- Validate implementation using Godot MCP, CLI and available tests.
- Verify external agent outputs before integrating them.
- Report failures and blockers explicitly.

## Git

The remote `origin` is a private GitHub repository. Push only when the user asks.

## Test-Driven Development

Implement every feature and bug fix test-first. This applies to delegated agents too.

1. Write one test for the next small piece of behavior.
2. Run it and confirm it fails, for the expected reason.
3. Make the smallest change that makes it pass.
4. Run the whole suite and confirm everything passes.
5. Repeat until the feature is complete.

- Do not write implementation code before its failing test.
- Do not weaken, skip or delete a test to make it pass. If a requirement changed, say so and update the test.
- If something cannot be tested automatically (for example, how it looks), say so and verify it another way.

## Running Tests

Tests use GUT 9.7.1 (`addons/gut/`). Run from the project root in PowerShell:

```powershell
.\run_tests.ps1                                  # whole suite
.\run_tests.ps1 '-gselect=test_goblin.gd'        # one file
.\run_tests.ps1 '-gselect=test_goblin.gd' '-gunit_test_name=test_near_miss'  # matching tests
```

- Quote the arguments, otherwise PowerShell may split them.
- If script execution is blocked: `powershell -ExecutionPolicy Bypass -File .\run_tests.ps1`.
- Set `$env:GODOT` if Godot is not on PATH or in `C:\Program Files\Godot\`.
- Exit code 0 means success. Use this script rather than calling GUT directly or from the editor panel: GUT alone reports success when a test file fails to parse.

### Writing Tests

- Put files in `tests/`, named `test_*.gd`, with functions named `test_*`.
- Start with `extends "res://tests/game_test.gd"` for the shared helpers.
- Use `make_config()` values, not `config/game_config.tres`, so tuning the game does not break tests. Add new config properties to `make_config()`.

## User Authority

The user owns all creative and game design decisions.

Do not invent gameplay mechanics, visual styles, lore, characters, progression systems or other creative requirements.

Ask for missing creative specifications instead of making assumptions.

Technical decisions must follow the project requirements.

## Game Design Document

@GAME_DESIGN.md

When the user asks to implement something, update `GAME_DESIGN.md` as part of that task.

- Record only what the user specified or confirmed, and what is actually implemented.
- Keep it accurate: change or remove entries when behavior changes.