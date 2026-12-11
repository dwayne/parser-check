# parser-check

A simple Elm application that uses [dwayne/parser](https://github.com/dwayne/parser/pull/1). It verifies that I can write and depend on a package from `dwayne/*` that contains kernel code.

## Usage

### via `elm reactor`

```bash
nix develop
elm reactor
```

Open http://localhost:8000/src/Main.elm in your browser and check that all the tests pass.
