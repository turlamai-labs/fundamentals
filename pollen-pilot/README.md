# Folio publication adapter

Run the following from the book root with full Racket 9.3. The same Folio commit
is pinned in [CI](../.github/workflows/book-validation.yml).

```sh
git clone https://github.com/turlamai-labs/folio.git /tmp/fundamentals-folio
git -C /tmp/fundamentals-folio checkout --detach b4a1e6b612c9b0f3ce8017f2e8d9ff7a08b68086
export PLTUSERHOME=$(mktemp -d)
racket /tmp/fundamentals-folio/scripts/install.rkt
raco folio build
raco folio check
racket ../scripts/preview.rkt --directory dist
```

Use a new target with `raco folio --output <path> build` to rebuild while the
previous output is still present. The manuscript adapter owns the book's URLs
and editorial checks. Folio owns reading, styling, indexing and rendering.

The homepage directory and the 18 historical chapter redirects are declared
in `folio.rktd` (`directory` and `redirects`) and rendered by Folio; keep all
28 entries in the outline exactly once.

The shared Chromium checks now require the grouped directory, exercise keyboard opening/closing of every group without JavaScript, compare chapter URLs with the index, check expanded layout at 390/900/1440 px and capture expanded homepage screenshots in both themes. This is browser coverage, not certification on physical devices or assistive technology.
