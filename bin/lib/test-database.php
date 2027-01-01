<?php

/**
 * Command line interface to the test database. The bin/ scripts run it inside the
 * test container, where ./bin is mounted:
 *
 *     php /var/www/html/bin/lib/test-database.php seed <scenario>
 *     php /var/www/html/bin/lib/test-database.php verify-isolation
 *
 * seed reinstalls WordPress in the test database, the way each PHPUnit run does,
 * then adds the scenario's content. verify-isolation reads its settings from the
 * environment; see bin/verify-test-isolation.sh.
 */

function fail(string $message): void
{
    fwrite(STDERR, "ERROR: $message\n");
    exit(1);
}

$command = $argv[1] ?? '';

if ($command === 'verify-isolation') {
    require_once __DIR__ . '/DatabaseIsolationVerifier.php';

    $results = DatabaseIsolationVerifier::verify_isolation();
    DatabaseIsolationVerifier::print_report($results, getenv('OUTPUT_FORMAT') ?: 'text');
    exit($results['overall_status'] === 'PASS' ? 0 : 1);
}

if ($command !== 'seed') {
    fail('Usage: test-database.php seed <scenario> | verify-isolation');
}

require_once __DIR__ . '/TestDatabaseFixture.php';

// Check the name before wiping anything.
$scenario = $argv[2] ?? '';
try {
    TestDatabaseFixture::require_scenario($scenario);
} catch (InvalidArgumentException $e) {
    fail($e->getMessage());
}

$tests_dir = getenv('WP_TESTS_DIR') ?: '/tmp/wordpress-tests-lib';
$config    = "$tests_dir/wp-tests-config.php";
if (!is_readable($config)) {
    fail("No WordPress test install at $tests_dir. Create it with: npm run test:php-setup");
}

// The installer defines WP_INSTALLING, so it needs a process of its own.
passthru(
    implode(' ', array_map('escapeshellarg', [PHP_BINARY, "$tests_dir/includes/install.php", $config])),
    $status
);
if ($status !== 0) {
    fail('Could not install WordPress in the test database');
}

// This has to stay in the global scope: WordPress keeps its state in globals.
define('DISABLE_WP_CRON', true);
define('WP_HTTP_BLOCK_EXTERNAL', true);
require_once $config;
require_once "$tests_dir/includes/functions.php";
tests_reset__SERVER();
require_once ABSPATH . 'wp-settings.php';

_delete_all_posts();

try {
    $created = TestDatabaseFixture::seed($scenario);
} catch (RuntimeException $e) {
    fail($e->getMessage());
}

echo "Seeded $scenario into " . DB_NAME . ":\n";
foreach ($created as $type => $ids) {
    printf("  %-13s %d\n", str_replace('_', ' ', $type), count($ids));
}
