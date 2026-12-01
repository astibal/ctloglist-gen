# ctloglist-gen

`ctloglist-gen` produces a signed Certificate Transparency log-key bundle for
OpenSSL. It is independent of any TLS client or proxy.

The generated list is derived from Apple's published CT log program. Apple is
the policy authority: `qualified`, `usable`, `readonly`, and `retired` entries
are retained; `pending`, `rejected`, and unknown entries are excluded.
Cloudflare Radar independently corroborates log URLs and API types. A lifecycle
state difference is reported as an audit warning because the two providers
apply different CT policies.

## Scope

This project publishes log keys and normalized policy metadata. The OpenSSL
`ct_log_list.cnf` output can verify that an SCT was signed by a listed log, but
it is not a complete implementation of Apple's CT enforcement policy. In
particular, applications remain responsible for SCT counts, operator diversity,
certificate-lifetime rules, and state transitions at the SCT timestamp.

This project does not consume Chrome's CT log list and must not be presented as
Chrome-compatible CT enforcement.

## Build and test

```sh
cmake -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
```

Dependencies are limited to a C++17 compiler, libcurl, OpenSSL, and
nlohmann-json.

## Local publication

Store a read-only Cloudflare Radar API token and the private signing key in:

```text
~/.config/ctloglist-gen/cloudflare-token
~/.config/ctloglist-gen/signing-key.pem
```

Then run:

```sh
./publish-local.sh
```

The default output directory is `/tmp/ctloglist-publish`:

```text
log_list.json       normalized Apple-derived metadata
log_list.sig        detached RSA/SHA-256 signature
ct_log_list.cnf     OpenSSL-compatible log-key bundle
policy-report.json  source provenance and cross-check report
```

The private signing key is never part of the repository or release. Consumers
must obtain and pin `ctloglist-signing-key.pem` through a trusted channel;
downloading it beside the signed artifact is not a trust bootstrap.

## Sources and policy boundaries

- Apple CT policy: https://support.apple.com/103214
- Apple CT log program: https://support.apple.com/103703
- Cloudflare Radar CT API: https://developers.cloudflare.com/api/resources/radar/subresources/ct/subresources/logs/
- Chrome third-party warning: https://googlechrome.github.io/CertificateTransparency/3p_libraries.html

Apple and Cloudflare do not sponsor or endorse this project. Their names are
used only to identify the upstream sources and policy boundaries.

## License

GPL-3.0-or-later. Upstream data remains subject to its providers' applicable
terms. The project publishes derived artifacts and provenance, not a mirror of
the raw upstream responses.
