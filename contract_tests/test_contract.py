"""Contract tests: SDK public API classes against a mock of the published spec.

Each test makes a real HTTP call through the SDK to Prism, which rejects the
request if it does not match spec/openapi-bundled.yaml (wrong path, parameter,
body or missing credentials). Each test then checks that the response was
deserialised into the SDK's model type. The `api_client` fixture runs every test
with both BasicAuth and the legacy ApiKeyAuth credentials.
"""

import pytest

import lilt
from lilt.exceptions import ApiException


def test_get_languages_returns_languages_response(api_client):
    result = lilt.LanguagesApi(api_client).get_languages()
    assert isinstance(result, lilt.LanguagesResponse)


def test_get_domains_with_required_query_parameter(api_client):
    result = lilt.DomainsApi(api_client).get_domains(key="contract-test-key")
    assert isinstance(result, lilt.DomainList)


def test_get_projects_with_query_parameters_returns_projects(api_client):
    result = lilt.ProjectsApi(api_client).get_projects(
        srclang="en", trglang="de", state="active", archived=False
    )
    assert isinstance(result, list) and result
    assert all(isinstance(project, lilt.Project) for project in result)


def test_retrieve_all_jobs_with_paging_returns_jobs(api_client):
    result = lilt.JobsApi(api_client).retrieve_all_jobs(offset=0, limit=10)
    assert isinstance(result, list) and result
    assert all(isinstance(job, lilt.Job) for job in result)


def test_get_job_with_path_parameter_returns_job(api_client):
    result = lilt.JobsApi(api_client).get_job(job_id=1)
    assert isinstance(result, lilt.Job)


def test_create_project_posts_a_json_body_and_returns_project(api_client):
    body = lilt.ProjectCreateParameters(name="Contract test project", memory_id=1)
    result = lilt.ProjectsApi(api_client).create_project(body)
    assert isinstance(result, lilt.Project)


def test_query_memory_returns_translation_memory_entries(api_client):
    result = lilt.MemoriesApi(api_client).query_memory(id=1, query="hello", n=3)
    assert isinstance(result, list)
    assert all(isinstance(entry, lilt.TranslationMemoryEntry) for entry in result)


def test_upload_file_sends_the_file_as_the_request_body(api_client):
    result = lilt.FilesApi(api_client).upload_file(
        name="contract.txt", body=b"Hello, world.", labels="contract"
    )
    assert isinstance(result, lilt.SourceFile)


def test_delete_project_returns_delete_response(api_client):
    result = lilt.ProjectsApi(api_client).delete_project(id=1)
    assert isinstance(result, lilt.ProjectDeleteResponse)


def test_delete_file_succeeds_without_a_response_body(api_client):
    assert lilt.FilesApi(api_client).delete_file(id=1) is None


def test_request_without_credentials_is_rejected(unauthenticated_client):
    """Guards the suite itself: if the mock stops enforcing auth, the tests above prove less."""
    with pytest.raises(ApiException) as error:
        lilt.LanguagesApi(unauthenticated_client).get_languages()
    assert error.value.status == 401
