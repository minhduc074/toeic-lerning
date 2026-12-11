import json
import unittest
from unittest.mock import patch

from toeic_tools.merge_import import bump_content_version


class _Auth:
    def access_token(self):
        return "test-token"


class ContentVersionTests(unittest.TestCase):
    @patch("toeic_tools.merge_import.firestore_write")
    @patch("toeic_tools.merge_import.firestore_read", return_value=None)
    def test_bootstraps_missing_version_document(self, read, write):
        bump_content_version(_Auth())

        read.assert_called_once_with("meta/contentVersion", unittest.mock.ANY)
        write.assert_called_once_with(
            "meta/contentVersion",
            {"version": 1},
            unittest.mock.ANY,
        )

    @patch("toeic_tools.merge_import.urllib.request.urlopen")
    @patch(
        "toeic_tools.merge_import.firestore_read",
        return_value={"version": 8},
    )
    def test_existing_version_uses_atomic_increment(self, read, urlopen):
        bump_content_version(_Auth())

        request = urlopen.call_args.args[0]
        payload = json.loads(request.data)
        self.assertTrue(request.full_url.endswith("/documents:commit"))
        self.assertEqual(
            payload["writes"][0]["transform"]["fieldTransforms"][0],
            {
                "fieldPath": "version",
                "increment": {"integerValue": "1"},
            },
        )
        self.assertEqual(
            payload["writes"][0]["transform"]["document"].split("/documents/")[-1],
            "meta/contentVersion",
        )


if __name__ == "__main__":
    unittest.main()
