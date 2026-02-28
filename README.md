Doesn't work:

```sh
rm -rf _build deps
mix deps.get
mix deps.compile
```

This works, but why not the above..

```sh
rm -rf _build deps
mix deps.get
mix deps.compile elixir_make
mix deps.compile
```

---

Works using nix, while commenting out:
`{:hidraw, "~> 0.2.2"}` in mix.exs

```sh
rm -rf _build deps
mix deps.get
mix deps.compile
mix deps.nix
mix deps.compile
nix build

# `devenv up` in other terminal
result/bin/phoenix_hidraw_error start
```
