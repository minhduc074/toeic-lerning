import unittest
from unittest.mock import patch

from toeic_tools.import_meta import sync_partindex_for_import


class _Auth:
    def access_token(self):
        return "test-token"


class PartIndexImportTests(unittest.TestCase):
    @patch("toeic_tools.import_meta.bump_content_version")
    @patch("toeic_tools.import_meta.firestore_patch")
    @patch("toeic_tools.import_meta.firestore_read")
    def test_publish_updates_group_ids_and_by_test(self, read, patch, bump):
        def fake_read(path, auth):
            if path == "meta/partIndex_5":
                return {
                    "groupIds": ["old"],
                    "byTest": {"H201": ["old"]},
                    "count": 1,
                }
            return None

        read.side_effect = fake_read
        reads, writes = sync_partindex_for_import(
            [("new", {"part": 5, "source": {"kind": "test", "testId": "H202"}})],
            _Auth(),
        )

        self.assertEqual(reads, 7)
        self.assertEqual(writes, 1)
        patch.assert_called_once_with(
            "meta/partIndex_5",
            {
                "groupIds": ["new", "old"],
                "byTest": {"H201": ["old"], "H202": ["new"]},
                "count": 2,
            },
            unittest.mock.ANY,
        )
        bump.assert_called_once()

    @patch("toeic_tools.import_meta.bump_content_version")
    @patch("toeic_tools.import_meta.firestore_patch")
    @patch("toeic_tools.import_meta.firestore_read")
    def test_unpublish_and_prune_remove_by_test_entries(self, read, patch, bump):
        def fake_read(path, auth):
            if path == "meta/partIndex_5":
                return {
                    "groupIds": ["a", "b", "c"],
                    "byTest": {"H201": ["a"], "H202": ["b", "c"]},
                    "count": 3,
                }
            return None

        read.side_effect = fake_read
        _, writes = sync_partindex_for_import(
            [
                ("a", {"part": 5, "source": {"kind": "test", "testId": "H201"}}),
                ("b", {"part": 5, "source": {"kind": "test", "testId": "H202"}}),
            ],
            _Auth(),
            publish=False,
            remove_ids={"c"},
        )

        self.assertEqual(writes, 1)
        patch.assert_called_once_with(
            "meta/partIndex_5",
            {"groupIds": [], "byTest": {}, "count": 0},
            unittest.mock.ANY,
        )
        bump.assert_called_once()

    @patch("toeic_tools.import_meta.bump_content_version")
    @patch("toeic_tools.import_meta.firestore_patch")
    @patch("toeic_tools.import_meta.firestore_read")
    def test_unchanged_import_does_not_rewrite(self, read, patch, bump):
        def fake_read(path, auth):
            if path == "meta/partIndex_5":
                return {
                    "groupIds": ["a"],
                    "byTest": {"H201": ["a"]},
                    "count": 1,
                }
            return None

        read.side_effect = fake_read
        reads, writes = sync_partindex_for_import(
            [("a", {"part": 5, "source": {"kind": "test", "testId": "H201"}})],
            _Auth(),
        )

        self.assertEqual(reads, 7)
        self.assertEqual(writes, 0)
        patch.assert_not_called()
        bump.assert_not_called()


if __name__ == "__main__":
    unittest.main()
