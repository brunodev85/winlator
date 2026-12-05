import importlib.util
import os
import struct
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('check_elf', ROOT / 'scripts/check-elf.py')
check_elf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_elf)
spec = importlib.util.spec_from_file_location('check_pe', ROOT / 'scripts/check-pe.py')
check_pe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_pe)
spec = importlib.util.spec_from_file_location('check_android_abi', ROOT / 'scripts/check-android-abi.py')
check_android_abi = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_android_abi)
spec = importlib.util.spec_from_file_location('check_apk', ROOT / 'scripts/check-apk.py')
check_apk = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_apk)
spec = importlib.util.spec_from_file_location('check_apk_armv7', ROOT / 'scripts/check-apk-armv7.py')
check_apk_armv7 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_apk_armv7)


class ElfChecks(unittest.TestCase):
    def write_elf(self, path, elf_class, machine):
        header = bytearray(64)
        header[:6] = b'\x7fELF' + bytes((elf_class, 1))
        struct.pack_into('<H', header, 18, machine)
        path.write_bytes(header)

    def test_architecture_mismatch_and_non_elf_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'test.so'
            self.write_elf(path, 1, 40)
            check_elf.check(path, 'arm32')
            with self.assertRaises(ValueError):
                check_elf.check(path, 'armhf')
            header = bytearray(path.read_bytes())
            struct.pack_into('<I', header, 36, 0x05000400)
            path.write_bytes(header)
            check_elf.check(path, 'armhf')
            with self.assertRaises(ValueError):
                check_elf.check(path, 'arm64')
            path.write_bytes(b'not an elf')
            with self.assertRaises(ValueError):
                check_elf.check(path, 'arm32')
            self.write_elf(path, 2, 183)
            check_elf.check(path, 'arm64')
            with self.assertRaises(ValueError):
                check_elf.check(path, 'arm32')

    def test_x86_elf_is_not_arm(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'wine'
            self.write_elf(path, 1, 3)
            check_elf.check(path, 'x86')
            with self.assertRaises(ValueError):
                check_elf.check(path, 'armhf')
            header = bytearray(path.read_bytes())
            header[5] = 2
            struct.pack_into('>H', header, 18, 3)
            path.write_bytes(header)
            with self.assertRaises(ValueError):
                check_elf.check(path, 'x86')

    def test_checked_in_native_library_is_arm64(self):
        native = ROOT / 'app/app/src/main/jniLibs/arm64-v8a/liboboe.so'
        if not native.exists():
            self.skipTest('app submodule not initialized')
        check_elf.check(native, 'arm64')
        with self.assertRaises(ValueError):
            check_elf.check(native, 'arm32')


class AndroidAbiChecks(unittest.TestCase):
    def test_detects_missing_and_wrong_architecture(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            reference = root / 'arm64'
            candidate = root / 'arm32'
            reference.mkdir()
            candidate.mkdir()
            (reference / 'libtest.so').write_bytes(b'reference')
            self.assertEqual(len(check_android_abi.audit(reference, candidate)), 1)
            header = bytearray(64)
            header[:6] = b'\x7fELF' + bytes((2, 1))
            struct.pack_into('<H', header, 18, 183)
            (candidate / 'libtest.so').write_bytes(header)
            self.assertEqual(len(check_android_abi.audit(reference, candidate)), 1)
            header[4] = 1
            struct.pack_into('<H', header, 18, 40)
            (candidate / 'libtest.so').write_bytes(header)
            self.assertEqual(check_android_abi.audit(reference, candidate), [])

    def test_empty_reference_is_not_a_pass(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(ValueError):
                check_android_abi.audit(tmp, tmp)


class ApkChecks(unittest.TestCase):
    def test_rejects_missing_or_incorrect_native_library(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'app.apk'
            arm64 = bytearray(64)
            arm64[:6] = b'\x7fELF' + bytes((2, 1))
            struct.pack_into('<H', arm64, 18, 183)
            with ZipFile(path, 'w') as apk:
                apk.writestr('AndroidManifest.xml', b'manifest')
                apk.writestr('assets/rootfs.tzst', b'archive')
                for name in check_apk.REQUIRED:
                    apk.writestr('lib/arm64-v8a/' + name, arm64)
            check_apk.check(path)
            with ZipFile(path, 'a') as apk:
                apk.writestr('lib/armeabi-v7a/libwrong.so', arm64)
            with self.assertRaises(ValueError):
                check_apk.check(path)


class Armv7ApkChecks(unittest.TestCase):
    def test_checks_architecture_and_exact_staged_assets(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            path = root / 'app.apk'
            assets = root / 'assets'
            header = bytearray(64)
            header[:6] = b'\x7fELF' + bytes((1, 1))
            struct.pack_into('<H', header, 18, 40)
            with ZipFile(path, 'w') as apk:
                apk.writestr('AndroidManifest.xml', b'manifest')
                for lib in check_apk_armv7.REQUIRED_LIBS:
                    apk.writestr('lib/armeabi-v7a/' + lib, header)
                for item in check_apk_armv7.REQUIRED_ASSETS:
                    staged = assets / item
                    staged.parent.mkdir(parents=True, exist_ok=True)
                    staged.write_bytes(b'armv7-content')
                    apk.writestr('assets/' + item, b'armv7-content')
            check_apk_armv7.check(path, assets)
            (assets / 'rootfs.tzst').write_bytes(b'wrong runtime')
            with self.assertRaises(ValueError):
                check_apk_armv7.check(path, assets)


class PEChecks(unittest.TestCase):
    def test_valid_x86_and_invalid_pe(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'kernel32.dll'
            image = bytearray(128)
            image[:2] = b'MZ'
            struct.pack_into('<I', image, 0x3c, 64)
            image[64:68] = b'PE\0\0'
            struct.pack_into('<H', image, 68, 0x14c)
            path.write_bytes(image)
            check_pe.check(path)
            struct.pack_into('<H', image, 68, 0x8664)
            path.write_bytes(image)
            with self.assertRaises(ValueError):
                check_pe.check(path)
            struct.pack_into('<I', image, 0x3c, 0xffffffff)
            path.write_bytes(image)
            with self.assertRaises(ValueError):
                check_pe.check(path)


class LandscapePatch(unittest.TestCase):
    def test_layout_when_applied(self):
        layout = ROOT / 'app/app/src/main/res/layout-land/main_activity.xml'
        if not layout.exists():
            self.skipTest('landscape patch not applied')
        tree = ElementTree.parse(layout)
        android = '{http://schemas.android.com/apk/res/android}'
        rail = tree.find('.//com.google.android.material.navigation.NavigationView')
        self.assertIsNotNone(rail)
        self.assertEqual(rail.get(android + 'tag'), 'rail')
        self.assertEqual(rail.get(android + 'layout_width'), '184dp')


class FragmentRestorationChecks(unittest.TestCase):
    def test_fragment_constructors_and_arguments_when_port_is_prepared(self):
        path = os.environ.get('ARMV7_SOURCE_DIR')
        if not path:
            self.skipTest('set ARMV7_SOURCE_DIR to the prepared source tree')
        root = Path(path) / 'app/src/main/java/com/winlator'
        for name, key in (
            ('ContainerFileManagerFragment', 'ARG_CONTAINER_ID'),
            ('ContainerDetailFragment', 'ARG_CONTAINER_ID'),
            ('InputControlsFragment', 'ARG_SELECTED_PROFILE_ID'),
        ):
            source = (root / (name + '.java')).read_text()
            self.assertIn('public ' + name + '() {}', source)
            self.assertIn('setArguments(args)', source)
            self.assertIn('getArguments()', source)
            self.assertIn(key, source)
        file_manager = (root / 'ContainerFileManagerFragment.java').read_text()
        self.assertIn('if (container == null)', file_manager)
        self.assertIn('showFragment(new ContainersFragment())', file_manager)
        self.assertIn('outState.putString(STATE_CURRENT_PATH, getCurrentWorkingPath())', file_manager)
        self.assertIn('savedInstanceState.getString(STATE_CURRENT_PATH)', file_manager)
        rules = (Path(path) / 'app/proguard-rules.pro').read_text()
        for name in ('ContainerFileManagerFragment', 'ContainerDetailFragment', 'InputControlsFragment'):
            self.assertIn('-keep public class com.winlator.' + name + ' { public <init>(); }', rules)


if __name__ == '__main__':
    unittest.main()
