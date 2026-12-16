# parse_args

A simple and lightweight command-line argument parser for MoonBit.

Parse boolean flags, string options, and repeated collections with support for
aliases, negatable flags, and combined short flags. Unknown options are treated
as positional arguments, not errors.

With `stop_early=true`, parsing stops at the first positional argument.
This includes `-`, undeclared `-1`, and unknown options. For example, if
only `verbose` is declared, `-1 --verbose` leaves both arguments positional.
Values consumed by options or collections do not trigger early stopping.

By default, `--` ends option parsing and is discarded. If parsing has
already stopped, the remaining arguments pass through unchanged, including
any `--` intended for a subcommand.

## Installation

`moon add moonbit-community/parse_args`

## Basic Usage

```moonbit check
///|
test {
  let result = @parse_args.parse(
    ["--verbose", "-o", "output.txt", "input.txt"],
    flags=["verbose"],
    options=["output", "o"],
  )

  // Access parsed arguments
  assert_true(result.flags.get("verbose") is Some(true))
  assert_true(result.options is { "o": "output.txt", .. })
  assert_true(result.positional is ["input.txt"])
}
```

## Example

```moonbit check
///|
test {
  // Define aliases: short flags map to long names
  let aliases = { "v": "verbose", "o": "output", "I": "include", "q": "quiet" }

  // Parse a complex command line with multiple features:
  // - Combined short flags: -vq (verbose + quiet)
  // - Option with value: -o output.txt (using alias)
  // - Negatable flag: --no-color (explicitly set to false)
  // - Collections: --include multiple times
  // - Key-value syntax: --format=json
  // - Positional arguments: input.txt
  let result = @parse_args.parse(
    [
      "-vq", // Combined short flags
       "-o", "output.txt", // Option with alias
       "--no-color", // Negatable flag
       "--include", "src", // Collection (first)
       "-I", "lib", // Collection (second, using alias)
       "--format=json", // Key-value syntax
       "input.txt", // Positional argument
    ],
    flags=["verbose", "quiet", "color"], // Define boolean flags
    options=["output", "format"], // Define string options
    collections=["include"], // Define repeated options
    negatable=["color"], // Allow --no-color
    aliases~, // Use the aliases map
  )

  // Access boolean flags
  assert_true(
    result.flags is { "verbose": true, "quiet": true, "color": false, .. },
  )

  // Access string options
  assert_true(
    result.options is { "output": "output.txt", "format": "json", .. },
  )

  // Access collections (multiple values)
  debug_inspect(
    result.collections.get("include"),
    content="Some([\"src\", \"lib\"])",
  )

  // Access positional arguments
  debug_inspect(result.positional, content="[\"input.txt\"]")
}
```

```moonbit check
///|
test {
  // Error handling: option requires a value
  let _ = @parse_args.parse(["--output"], options=["output"]) catch {
    ParseError(msg) => {
      debug_inspect(msg, content="\"Option --output requires a value\"")
      return
    }
  }
  fail("Should have raised an error")
}
```

## What It Does

- Parse boolean flags (`--verbose`, `-v`, combined `-vq`)
- Parse string options (`--output file.txt`, `--output=file.txt`)
- Parse repeated options (collections: `--include src --include lib`)
- Support aliases (`-v` → `--verbose`)
- Negatable flags (`--no-verbose`)
- Reject values for boolean flags (`--verbose=true`)
- Reject conflicting or invalid argument declarations
- Handle `--` separator (everything after is positional)
- Stop early for subcommand parsing (`stop_early=true`)
- Treat unknown options as positional arguments

## What It Doesn't Do

- No automatic help generation
- No required argument checking
- No type conversion (all values are strings)
- No default values
- No environment variable support
