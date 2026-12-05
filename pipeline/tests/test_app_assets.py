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
