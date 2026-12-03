# AGENTS.md

This client is generated from LILT's public OpenAPI spec with `openapi-generator`. Do not hand-edit generated files: the next regeneration reverts the edit.

## Where changes come from

API changes come from the spec through `.github/workflows/regenerate.yml` (weekdays, or run it by hand with `force` / `bump`). It downloads `https://support.lilt.com/api-reference/openapi-bundled.yaml`, validates it, picks the next version (`scripts/next-version.sh`, using `oasdiff`: breaking = major, other API change = minor, none = patch), regenerates, and opens a PR on branch `openapi-bindings`. A human reviews and merges it.

Generated, so never edit by hand: `lilt/api/`, `lilt/models/`, `docs/`, `README.md`, `setup.py`, `pyproject.toml`, `lilt/__init__.py`, `lilt/api_client.py`, `lilt/rest.py`, `lilt/exceptions.py`, `lilt/configuration.py`, `test/test_*.py` stubs, `.openapi-generator/`. To change how they look, change the spec or a template.

## Hand-maintained files

| Path | Why |
| --- | --- |
| `.openapi-generator-ignore` | Lists what the generator must not overwrite. |
| `openapi-generator-config.yaml` | Generator options. The generator version is in `.openapi-generator/VERSION`; do not upgrade it as a side effect of a spec change. |
| `templates/configuration.mustache` | Keeps the legacy `ApiKeyAuth` credential working (see below). |
| `templates/pyproject.mustache` | Names the PyPI distribution `lilt-python` (the stock template uses the import name `lilt`, which is a different PyPI project). |
| `spec/openapi-bundled.yaml` | Snapshot of the spec the code was generated from. Replaced by `regenerate.yml`. |
| `scripts/`, `contract_tests/`, `test/test_configuration_auth.py` | Tooling and tests. |
| `workflow_tests/`, `test_resources/` | Live staging suites (run by `smoke.yml`, never a PR gate). |
| `.github/`, `.gitignore`, `requirements.txt`, `test-requirements.txt`, `tox.ini`, `setup.cfg`, `.travis.yml`, `.gitlab-ci.yml`, `git_push.sh`, `LICENSE.md` | CI, release and packaging config. |

### Legacy `ApiKeyAuth`

The spec declares only `BasicAuth`. Customers still configure `Configuration(api_key={'ApiKeyAuth': key})`. `templates/configuration.mustache` keeps that working: the key is sent as HTTP Basic (key as username and password), never in the URL, and is also offered under the name `BasicAuth`, because generated API methods list only `BasicAuth`. `test/test_configuration_auth.py` and the contract tests cover it.

## Run it locally

Needs Docker, Python 3.10+, Node 22.

```sh
# Regenerate in place from a spec (version without "v"):
scripts/regenerate.sh spec/openapi-bundled.yaml 3.2.0

# Unit tests:
pip install -r requirements.txt -r test-requirements.txt
pytest test

# Contract tests (calls through the SDK against a Prism mock of the spec snapshot):
npx --yes @stoplight/prism-cli@5.16.0 mock spec/openapi-bundled.yaml -p 4010 &
pytest contract_tests            # CONTRACT_API_HOST=http://127.0.0.1:4011 for another port
```

## Releases

`ci.yml` is the PR gate (offline). Merging to `master` runs `publish.yml`: it reads `VERSION` in `setup.py`, and if tag `v<version>` does not exist it publishes to PyPI (trusted publishing, environments `pypi` and `testpypi`), then creates the tag and GitHub release at that commit. If the tag exists, nothing happens. To release, merge a PR that changes the version (normally the regeneration PR). A failed publish can be re-run.
