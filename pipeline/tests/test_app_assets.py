from kanjiapp_pipeline.app_assets import export_app_assets
from kanjiapp_pipeline.build_db import build_content_db


def test_export_app_assets(tmp_path, fixtures):
    build = tmp_path / "build"
    (tmp_path / "none").mkdir()
    build_content_db(build / "content.db", fixtures, tmp_path / "none", 20261205)
    (build / "fonts").mkdir()
    (build / "fonts" / "A.ttf").write_bytes(b"x")
    (build / "fonts" / "OFL-A.txt").write_text("ofl")
    export_app_assets(build, tmp_path / "app")
    assert (tmp_path / "app/assets/content_version.txt").read_text() == "20261205"
    assert (tmp_path / "app/assets/content.db").exists()
    assert (tmp_path / "app/assets/fonts/A.ttf").exists() and (tmp_path / "app/assets/licenses/OFL-A.txt").exists()


def test_export_refuses_missing_content_db(tmp_path):
    import pytest

    (tmp_path / "build").mkdir()
    with pytest.raises(FileNotFoundError, match="build dulu"):
        export_app_assets(tmp_path / "build", tmp_path / "app")
    assert not (tmp_path / "build" / "content.db").exists(), "sqlite3.connect tidak boleh membuat file kosong"


def test_build_with_violations_does_not_leave_content_db(tmp_path, monkeypatch):
    import kanjiapp_pipeline.__main__ as cli
    from kanjiapp_pipeline.build_db import BuildResult

    def fake_build(out, *_):
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(b"db")
        return BuildResult(["X: pelanggaran"], "laporan")

    monkeypatch.setattr(cli, "BUILD", tmp_path / "build")
    monkeypatch.setattr(cli, "build_content_db", fake_build)
    assert cli._build() == 1
    assert not (tmp_path / "build" / "content.db").exists(), "perintah app tidak boleh bisa menyalin hasil yang gagal"
    assert (tmp_path / "build" / "content.gagal.db").read_bytes() == b"db"
