"""Fixtures for the contract tests.

The tests call the SDK against a Prism mock server started from
spec/openapi-bundled.yaml. Prism validates every request (path, parameters,
body, security scheme) against the spec, so a call the spec does not allow
fails. Start the mock first:

    npx --yes @stoplight/prism-cli@5.16.0 mock spec/openapi-bundled.yaml -p 4010

Set CONTRACT_API_HOST to use another address (for example when the port is
taken). Nothing here needs credentials or a network beyond localhost.
"""

import os
import socket
from urllib.parse import urlparse

import pytest

import lilt

API_HOST = os.environ.get("CONTRACT_API_HOST", "http://127.0.0.1:4010")
API_KEY = "contract-test-key"


@pytest.fixture(scope="session", autouse=True)
def mock_server_is_up() -> None:
    parsed = urlparse(API_HOST)
    try:
        socket.create_connection((parsed.hostname, parsed.port), timeout=3).close()
    except OSError as error:
        pytest.fail(
            f"No mock server at {API_HOST} ({error}). Start it with: "
            "npx --yes @stoplight/prism-cli@5.16.0 mock spec/openapi-bundled.yaml -p 4010",
            pytrace=False,
        )


@pytest.fixture(params=["BasicAuth", "ApiKeyAuth"])
def api_client(request: pytest.FixtureRequest):
    """An ApiClient configured with each of the two supported ways to set credentials."""
    if request.param == "BasicAuth":
        configuration = lilt.Configuration(host=API_HOST, username=API_KEY, password=API_KEY)
    else:
        # Legacy scheme: not in the spec, kept for customers who still configure it.
        configuration = lilt.Configuration(host=API_HOST, api_key={"ApiKeyAuth": API_KEY})
    with lilt.ApiClient(configuration) as client:
        yield client


@pytest.fixture
def unauthenticated_client():
    with lilt.ApiClient(lilt.Configuration(host=API_HOST)) as client:
        yield client
