# Eink - Elixir TUI Framework

Port of npm's [Ink](https://github.com/vadimdemedes/ink) (React for CLIs) to Elixir. A declarative TUI framework with flexbox layout, component lifecycle, and input handling — serving as a modern replacement for Ratatouille.

## Quick Context

- **Language**: Elixir ~> 1.15
- **Package Manager**: Mix
- **Testing**: ExUnit (861 tests ported from Ink, all tagged `:pending`)
- **Type Checking**: Dialyzer
- **Linting**: Credo

## Essential Commands

```bash
# Development
mix deps.get                          # Install dependencies
mix compile                           # Compile the project

# Testing
mix test                              # Run passing tests (pending excluded)
mix test --include pending            # Run ALL tests including pending
mix test --only pending               # Run only pending (unimplemented) tests
mix test test/eink/input/input_parser_test.exs  # Run single test file
mix test test/eink/layout/ --trace    # Run directory with full output
mix test --cover                      # Run with coverage report

# Type Checking
mix dialyzer                          # Run Dialyzer

# Linting & Formatting
mix format                            # Format code
mix format --check-formatted          # Check formatting (CI)
mix credo --strict                    # Run Credo with all checks
```

## Architecture (maps to Ink's modules)

| Eink Module Area | Ink Equivalent | Purpose |
|---|---|---|
| `Eink.Components.*` | `src/components/` | Box, Text, Static, Transform, Newline, Spacer |
| `Eink.Hooks.*` | `src/hooks/` | UseInput, UsePaste, UseFocus, UseCursor, UseApp, etc. |
| `Eink.Dom.*` | `src/dom.ts` | Virtual DOM: DOMElement, DOMNode, TextNode |
| `Eink.Layout.*` | `yoga-layout` | Flexbox engine (position, margin, padding, flex, overflow) |
| `Eink.Render.*` | `src/render*.ts` | Reconciler, render pipeline, render-to-string |
| `Eink.Input.*` | `src/input-parser.ts` | ANSI tokenizer, input parser, kitty keyboard protocol |
| `Eink.Output.*` | `src/output.ts` | 2D canvas, cursor helpers, log-update, text measurement |
| `Eink.Styles.*` | `src/styles.ts` | Border rendering, background fill, text width calculation |

## Project Structure

```
eink/
├── lib/eink.ex                      # Public API: render/2, render_to_string/2, measure_element/1
├── lib/eink/
│   ├── components/                  # Box, Text, Static, Transform, Newline, Spacer
│   ├── hooks/                       # UseInput, UsePaste, UseFocus, UseCursor, UseApp, etc.
│   ├── dom/                         # Virtual DOM nodes (DOMElement, TextNode)
│   ├── layout/                      # Flexbox engine
│   ├── render/                      # Reconciler, render pipeline
│   ├── input/                       # ANSI tokenizer, input parser, kitty protocol
│   ├── output/                      # 2D canvas, cursor, log-update, measure
│   └── styles/                      # Borders, backgrounds, colors
├── test/
│   ├── eink/{components,hooks,input,layout,output,render,styles}/
│   └── support/                     # MockStdout, MockStdin, Renderer, ColorHelpers
├── mix.exs
└── AGENTS.md
```

## Code Style

### Naming
- **Modules**: `PascalCase` — `Eink.Components.Box`, `Eink.Input.Parser`
- **Functions/variables**: `snake_case` — `render_element`, `child_nodes`
- **Files**: `snake_case.ex` — `input_parser.ex`, `cursor_helpers.ex`

### Module Layout
```elixir
defmodule Eink.Components.Box do
  @moduledoc "Flexbox container element."

  @type t :: %__MODULE__{children: [Eink.Dom.DOMNode.t()], style: Eink.Styles.t()}
  defstruct [:children, :style]

  alias Eink.{Dom, Layout, Styles}

  @spec render(t()) :: iodata()
  def render(%__MODULE__{} = box) do
    # ...
  end

  defp compute_layout(box), do: # ...
end
```

### Types and Specs
- Always add `@spec` for public functions
- Use `@type t` for struct types, `@type` for reusable types
- Prefer specific types over `any()` or `term()`

### Error Handling
- `{:ok, result}` / `{:error, reason}` for recoverable errors
- `raise` only for programmer errors (e.g., Box inside Text)

### Imports and Aliases
- Group: stdlib → external deps → local modules
- Prefer `alias` over `import` for clarity
- Use `import` with `only:` when needed

### Pattern Matching
- Use function head patterns for dispatch
- Guards for additional constraints
- Match structs explicitly: `%Box{style: style}`

## Testing Guidelines

Tests mirror Ink's test suite 1:1. Every Ink test has an Elixir equivalent tagged `:pending`.

```elixir
defmodule Eink.Layout.FlexTest do
  use ExUnit.Case, async: true

  describe "flex grow" do
    @tag :pending
    test "grows equally" do
      assert false, "not implemented"
    end
  end
end
```

**Workflow**: Pick a pending test, implement the feature, remove `@tag :pending`.

### Test Support Modules
- `Eink.TestSupport.MockStdout` — captures rendered frames, configurable columns/rows
- `Eink.TestSupport.MockStdin` — simulates keyboard input, tracks raw mode
- `Eink.TestSupport.Renderer` — test harness with render/get_output/rerender
- `Eink.TestSupport.ColorHelpers` — force ANSI colors for deterministic output

### Test Categories (861 total)
| Area | Files | Tests | Key features tested |
|---|---|---|---|
| Components | 5 files | ~150 | Box, Text, Static, Transform, Newline, Spacer, errors, exit |
| Layout | 14 files | ~160 | Flex, direction, wrap, align, justify, margin, padding, gap, overflow, position |
| Styles | 3 files | ~70 | Borders, backgrounds, text width |
| Hooks | 7 files | ~100 | useInput, usePaste, useFocus, useBoxMetrics |
| Input | 4 files | ~190 | ANSI tokenizer, sanitizer, input parser, kitty keyboard |
| Output | 7 files | ~100 | Cursor, log-update, measure, sync writes, terminal resize |
| Render | 3 files | ~90 | Reconciler, render pipeline, render-to-string |

## Guardrails

**DO NOT:**
- Use `any()` type or disable Dialyzer warnings
- Add runtime dependencies without justification
- Break the public API without major version bump

**DO:**
- Run `mix format` before committing
- Run `mix credo --strict` to catch style issues
- Add `@spec` to all public functions
- Write `@moduledoc` for all public modules
- Remove `@tag :pending` when implementing a test
