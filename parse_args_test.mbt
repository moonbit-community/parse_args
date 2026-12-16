// Copyright 2026 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
test "parse basic flags" {
  let result = @parse_args.parse(["--verbose", "-q", "file.txt"], flags=[
    "verbose", "q",
  ])
  debug_inspect(result.flags.get("verbose"), content="Some(true)")
  debug_inspect(result.flags.get("q"), content="Some(true)")
  debug_inspect(result.positional, content="[\"file.txt\"]")
}

///|
test "parse options with values" {
  let result = @parse_args.parse(["--output", "file.txt", "-v"], flags=["v"], options=[
    "output",
  ])
  debug_inspect(result.options.get("output"), content="Some(\"file.txt\")")
  debug_inspect(result.flags.get("v"), content="Some(true)")
}

///|
test "parse collections" {
  let result = @parse_args.parse(["--include", "src", "--include", "lib"], collections=[
    "include",
  ])
  debug_inspect(
    result.collections.get("include"),
    content="Some([\"src\", \"lib\"])",
  )
}

///|
test "parse with aliases" {
  let aliases = { "v": "verbose", "o": "output" }
  let result = @parse_args.parse(
    ["-v", "-o", "file.txt"],
    flags=["verbose"],
    options=["output"],
    aliases~,
  )
  debug_inspect(result.flags.get("verbose"), content="Some(true)")
  debug_inspect(result.options.get("output"), content="Some(\"file.txt\")")
}

///|
test "parse negatable flags" {
  let result = @parse_args.parse(["--no-verbose"], flags=["verbose"], negatable=[
    "verbose",
  ])
  debug_inspect(result.flags.get("verbose"), content="Some(false)")
}

///|
test "parse with double dash" {
  let result = @parse_args.parse(["--verbose", "--", "--not-a-flag"], flags=[
    "verbose",
  ])
  debug_inspect(result.flags.get("verbose"), content="Some(true)")
  debug_inspect(result.positional, content="[\"--not-a-flag\"]")
}

///|
test "parse key-value syntax" {
  let result = @parse_args.parse(["--output=file.txt"], options=["output"])
  debug_inspect(result.options.get("output"), content="Some(\"file.txt\")")
}

///|
test "parse combined short flags" {
  let result = @parse_args.parse(["-vq"], flags=["v", "q"])
  debug_inspect(result.flags.get("v"), content="Some(true)")
  debug_inspect(result.flags.get("q"), content="Some(true)")
}

///|
test "demonstrate examples" {
  // This test demonstrates the examples work without running println
  let result1 = @parse_args.parse(
    ["--verbose", "-o", "output.txt", "input.txt"],
    flags=["verbose"],
    options=["output", "o"],
  )
  debug_inspect(result1.flags.get("verbose"), content="Some(true)")
  debug_inspect(result1.options.get("o"), content="Some(\"output.txt\")")
  debug_inspect(result1.positional, content="[\"input.txt\"]")
  let result2 = @parse_args.parse(
    ["--include", "src", "--include", "lib", "main.mbt"],
    collections=["include"],
  )
  debug_inspect(
    result2.collections.get("include"),
    content="Some([\"src\", \"lib\"])",
  )
  debug_inspect(result2.positional, content="[\"main.mbt\"]")
}

///|
test "parse - and -1" {
  let result = @parse_args.parse(["-", "-1", "file.txt"])
  debug_inspect(result.positional, content="[\"-\", \"-1\", \"file.txt\"]")
}

///|
test "parse subcommands" {
  let result = @parse_args.parse(["--help", "hello"], stop_early=true, flags=[
    "help",
  ])
  debug_inspect(
    result.positional,
    content=(
      #|["hello"]
    ),
  )
}

///|
test "stop_early uses the first positional argument regardless of spelling" {
  let cases : ReadOnlyArray[String] = [
    "run", "-", "-1", "-x", "-vx", "--unknown",
  ]
  for first in cases {
    let stopped = @parse_args.parse(
      [first, "--verbose", "--", "-v"],
      flags=["verbose", "v"],
      stop_early=true,
    )
    assert_eq(stopped.positional, [first, "--verbose", "--", "-v"])
    assert_true(stopped.flags.is_empty())
    let normal = @parse_args.parse([first, "--verbose"], flags=["verbose", "v"])
    assert_eq(normal.positional, [first])
    assert_eq(normal.flags.get("verbose"), Some(true))
    assert_eq(normal.flags.get("v"), None)
  }
}

///|
test "consumed values and declared numeric flags do not stop parsing" {
  let result = @parse_args.parse(
    ["--output", "file", "-I", "-1", "-1", "--", "-1"],
    flags=["1"],
    options=["output"],
    collections=["I"],
    stop_early=true,
  )
  assert_eq(result.options.get("output"), Some("file"))
  assert_true(result.collections.get("I") is Some(["-1"]))
  assert_eq(result.flags.get("1"), Some(true))
  assert_eq(result.positional, ["-1"])
}

///|
test "reject values for boolean flags" {
  let _ = @parse_args.parse(["--verbose=true"], flags=["verbose"]) catch {
    ParseError(msg) => {
      debug_inspect(msg, content="\"Flag --verbose does not take a value\"")
      return
    }
  }
  fail("Should have raised an error")
}

///|
test "unknown negatable flags are positional" {
  let result = @parse_args.parse(["--no-cache"], flags=["cache"])
  debug_inspect(result.flags.get("cache"), content="None")
  debug_inspect(result.positional, content="[\"--no-cache\"]")
}

///|
test "options consume values that look like flags" {
  let result = @parse_args.parse(["--output", "--name"], options=["output"])
  debug_inspect(result.options.get("output"), content="Some(\"--name\")")
}

///|
test "combined short flags do not partially apply unknown groups" {
  let result = @parse_args.parse(["-az"], flags=["a"])
  debug_inspect(result.flags.get("a"), content="None")
  debug_inspect(result.positional, content="[\"-az\"]")
}

///|
test "reject conflicting declarations" {
  let _ = @parse_args.parse([], flags=["output"], options=["output"]) catch {
    ParseError(msg) => {
      debug_inspect(
        msg,
        content="\"Argument output cannot be both a flag and an option\"",
      )
      return
    }
  }
  fail("Should have raised an error")
}

///|
fn reject_negation_conflict(
  flags~ : ArrayView[String] = ["color"],
  options~ : ArrayView[String] = [],
  collections~ : ArrayView[String] = [],
  aliases~ : Map[String, String] = Map([]),
) -> Unit raise {
  let _ = @parse_args.parse([], flags~, options~, collections~, aliases~, negatable=[
    "color",
  ]) catch {
    ParseError(msg) => {
      assert_eq(msg, "Argument no-color conflicts with negatable flag color")
      return
    }
  }
  fail("Accepted a conflicting declaration")
}

///|
test "reject declarations shadowed by a negated flag before reading args" {
  reject_negation_conflict(flags=["color", "no-color"])
  reject_negation_conflict(options=["no-color"])
  reject_negation_conflict(collections=["no-color"])
  reject_negation_conflict(aliases={ "no-color": "color" })
}

///|
test "a negated alias also reserves its spelling" {
  let _ = @parse_args.parse(
    [],
    flags=["color"],
    negatable=["color"],
    aliases={ "c": "color" },
    options=["no-c"],
  ) catch {
    ParseError(msg) => {
      assert_eq(msg, "Argument no-c conflicts with negatable flag color")
      return
    }
  }
  fail("Accepted a conflicting declaration")
}

///|
test "no- remains available for ordinary options" {
  let result = @parse_args.parse(["--no-color", "red"], flags=["color"], options=[
    "no-color",
  ])
  assert_eq(result.options.get("no-color"), Some("red"))
}

///|
test "reject negatable declarations without matching flag" {
  let _ = @parse_args.parse([], negatable=["color"]) catch {
    ParseError(msg) => {
      debug_inspect(
        msg,
        content="\"Negatable argument color must be declared as a flag\"",
      )
      return
    }
  }
  fail("Should have raised an error")
}
