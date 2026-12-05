import pytest

from make_fixtures import write_all


@pytest.fixture(scope="session")
def fixtures(tmp_path_factory):
    return write_all(tmp_path_factory.mktemp("raw"))
