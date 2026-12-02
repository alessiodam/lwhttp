# Testing

LWHTTP is tested on the host, in an emulator and on real hardware. All of it runs in CI on every push to `main`.

## Host

```sh
make test
```

Compiles the protocol code (parser, header store, writer, URLs, tokens) for the host and runs the shared unit suite.
CI runs it with gcc and clang, with AddressSanitizer and UndefinedBehaviorSanitizer, at `-O2`, and as a 32-bit
build.

```sh
make coverage GCOVR=gcovr
make fuzz FUZZ_SECONDS=60
```

`coverage` reports line and branch coverage of `src/`. `fuzz` runs libFuzzer harnesses for the parser, URL
handling and the remaining utilities, starting from the seed corpora in `tests/fuzz/corpus`.

## HTTPTEST

`HTTPTEST` is a calculator program that runs the same unit suite on the eZ80 and then exercises the client against
real servers: HTTP and HTTPS, keep-alive, chunked bodies, uploads, redirects, aborts, cancellation, parallel
clients, failure cases, TLS limits and WebSocket upgrades.

```sh
make httptest
```

Passing tests are listed on screen in green. Failures appear in red and are written, with the request timings,
connection statistics and lwIP-CE's error trace, to the `HTTPLOG` appvar so they can be pulled from the calculator
for diagnosis.

## Emulator

```sh
make emulator-test CEBOX_ROM=/path/to/rom LWIP_DIST=../lwip-ce/build CLIBS=clibs.8xg TRUSTSTORE=lwIPCERT.8xv
```

Runs HTTPTEST in [CEbox](https://github.com/alessiodam/CEbox) through `cebox test` and
`tests/device/httptest.test.lua`. The test installs lwIP-CE, plugs in CEbox's emulated Ethernet adapter, runs
HTTPTEST and reads the verdict from `HTTPLOG`, which it also writes to `tests/device/HTTPLOG.txt`. `HTTPTEST_MODE`
picks the suite:

| Mode | What runs |
| --- | --- |
| `offline` | The unit suite and the offline client checks. The default, needs no network. |
| `full` | Adds the network suite against a local httpbin, example.com and the failure cases. |
| `extended` | Adds the TLS chain probes against third-party hosts and the WebSocket upgrade. |

The network reaches this computer through CEbox's built-in NAT, which needs no root. The plain HTTP cases talk to
[httpbin](https://github.com/psf/httpbin) at `192.168.84.1`, ports 8080 and 8081 (the second port is a separate origin
for the cross-origin redirect checks), which the test maps to `127.0.0.1`:

```sh
python3 -m venv ~/.httpbin && ~/.httpbin/bin/pip install httpbin gunicorn
~/.httpbin/bin/gunicorn -D -k gthread --threads 8 -b 127.0.0.1:8080 -b 127.0.0.1:8081 httpbin:app
```

In CI, [CEbox-action](https://github.com/alessiodam/CEbox-action) installs CEbox, decrypts the ROM and runs the test.

If the `extended` suite runs out of time, raise `HTTPTEST_TIMEOUT` (seconds, 1800 by default).

## Continuous integration

| Workflow | What it does |
| --- | --- |
| CI | Lint, ABI check, host tests, coverage, fuzzing, the CE build with a size budget, and the `full` and `extended` emulator runs |
| Release | Runs CI for a `v*` tag and publishes the release with checksums and build provenance |
| Nightly | Builds against lwIP-CE `master` to catch upstream changes early |
| CodeQL | Static security analysis |
| Docs | Builds this site and checks that every export is documented |
