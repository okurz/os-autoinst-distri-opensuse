# SUSE's openQA tests
#
# Copyright SUSE LLC
# SPDX-License-Identifier: FSFAP

# Summary: Run a custom test or a reproducer from a bug report
# - run custom shell commands
# - download a script or executable and run it
# - run custom shell commands afterwards
# Maintainer: QE Core <qe-core@suse.com>

use Mojo::Base 'consoletest';
use testapi;

sub commands {
    my ($name) = @_;
    return grep { /\S/ } split /\r?\n/, get_var($name, '');
}

sub run {
    select_console get_var('CUSTOM_TEST_CONSOLE', 'user-console');
    my $timeout = get_var('CUSTOM_TEST_TIMEOUT', 300);
    assert_script_run $_, timeout => $timeout for commands('CUSTOM_TEST_PRE_COMMANDS');
    my $exit_code = 0;
    if (my $url = get_var('CUSTOM_TEST_URL')) {
        $url =~ s/'/'\\''/g;
        assert_script_run "curl -sSfL -o /tmp/custom_test '$url' && chmod +x /tmp/custom_test";
        $exit_code
          = script_run '(set -o pipefail; /tmp/custom_test 2>&1 | tee /tmp/custom_test.log)',
          timeout => $timeout;
        upload_logs '/tmp/custom_test.log', failok => 1;
    }
    assert_script_run $_, timeout => $timeout for commands('CUSTOM_TEST_POST_COMMANDS');
    die "Custom test timed out after $timeout seconds: the problem might reproduce\n" unless defined $exit_code;
    die "Custom test exited with code $exit_code: the problem reproduces\n" if $exit_code;
}

1;
