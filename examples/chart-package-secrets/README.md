# Scanning packaged charts for secrets

Helm can include files such as local values overrides in a packaged chart.
Use `.helmignore` to keep those files out of the package, and scan the resulting
archive for recognizable credentials before publishing it. The example uses
Helm and [Gitleaks](https://github.com/gitleaks/gitleaks#scanning-archives) v8
with the `dir` command and archive scanning support. Both tools must be on
`PATH`. The script also uses `tar` to verify that the package is readable.

Copy [check-chart-package.sh](check-chart-package.sh) into your chart repository
and add this to your `ct` configuration:

```yaml
additional-commands:
  - >-
    sh ./check-chart-package.sh {{ printf "%q" .Path }}
```

Run `ct lint` from the repository root. For each chart under test, the script
packages the chart in a temporary directory, scans the archive, and returns a
nonzero status if packaging or scanning fails. The script scans an exact
copy with a `.tar.gz` extension so Gitleaks recognizes the archive. The
scanner uses its built-in rules with redacted output.

Also scan the exact archive your release job will publish. Release packaging
can differ from lint packaging, for example when the job sets a chart version.

```sh
helm package charts/example --destination dist
sh ./check-chart-package.sh --archive dist/example-0.1.0.tgz
# Publish this same archive only after the check succeeds.
```

Use the script and scanner from a trusted revision in the publishing job. Keep
publishing credentials out of jobs that run code from untrusted pull requests.
Pattern matching can miss credentials. Gitleaks may skip nested archives,
including packaged `.tgz` dependencies, so scan dependency charts separately.
Store credentials outside the chart and have workloads use references to
existing secrets or a workload identity.
