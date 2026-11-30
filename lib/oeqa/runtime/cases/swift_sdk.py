#
# SPDX-License-Identifier: MIT
#

# Runs the programs that ci/test-sdk.sh compiled with the SDK on the target,
# to check that what the SDK produces runs against the Swift runtime of the
# image, or with the static runtime linked in. SWIFT_SDK_TEST_PROGRAM names
# the first program, see ci/kas/common.yml. The static one is next to it.

import os

from oeqa.runtime.case import OERuntimeTestCase
from oeqa.core.decorator.depends import OETestDepends
from oeqa.runtime.decorator.package import OEHasPackage


class SwiftSDKTest(OERuntimeTestCase):

    def run_program(self, program, expected):
        dst = '/tmp/swift-sdk-test'
        status, output = self.target.copyTo(program, dst)
        self.assertEqual(status, 0, msg='Copying %s failed: %s' % (program, output))

        status, output = self.target.run(dst)
        self.target.run('rm -f %s' % dst)
        self.assertEqual(status, 0, msg='%s failed: %s' % (dst, output))
        self.assertIn(expected, output)

    @OETestDepends(['ssh.SSHTest.test_ssh'])
    @OEHasPackage(['swift-foundation'])
    def test_swift_sdk_program(self):
        program = self.td.get('SWIFT_SDK_TEST_PROGRAM', '')
        self.assertTrue(os.path.isfile(program),
                        msg='%s not found, run ci/test-sdk.sh first' % program)
        self.run_program(program, 'Hello from the Swift SDK, 1970-01-01T00:00:00Z')

    # The program that ci/test-sdk.sh linked against the static runtime, when
    # the SDK carries it (SWIFT_STATIC_STDLIB). It needs no Swift library of
    # the image.
    @OETestDepends(['ssh.SSHTest.test_ssh'])
    def test_swift_sdk_static_program(self):
        program = os.path.join(os.path.dirname(self.td.get('SWIFT_SDK_TEST_PROGRAM', '')), 'hello-static')
        if self.td.get('SWIFT_STATIC_STDLIB') != '1' or self.td.get('TCLIBC') != 'glibc':
            self.skipTest('The SDK has no static Swift runtime')
        self.assertTrue(os.path.isfile(program),
                        msg='%s not found, run ci/test-sdk.sh first' % program)
        self.run_program(program, 'Hello from the static Swift runtime, 30')
