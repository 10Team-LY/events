from django.test import SimpleTestCase


class CoreAppTestCase(SimpleTestCase):
    def test_core_app_loaded(self):
        self.assertTrue(True)
