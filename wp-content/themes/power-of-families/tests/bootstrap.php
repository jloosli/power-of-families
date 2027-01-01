<?php

/**
 * PHPUnit bootstrap file.
 *
 * @package Power_Of_Families
 */

$_tests_dir = getenv('WP_TESTS_DIR');

if (! $_tests_dir) {
	$_tests_dir = rtrim(sys_get_temp_dir(), '/\\') . '/wordpress-tests-lib';
}

if (! file_exists($_tests_dir . '/includes/functions.php')) {
	echo "Could not find {$_tests_dir}/includes/functions.php, have you run bin/install-wp-tests.sh ?" . PHP_EOL;
	exit(1);
}

// The install is cached in a volume, and only install-wp-tests.sh replaces it, so
// after a WP_VERSION bump a bare `phpunit` would pass against the old WordPress.
$_wp_wanted    = (string) getenv('WP_VERSION');
$_version_file = getenv('WP_CORE_DIR') . '/wp-includes/version.php';

if (preg_match('/^\d+\.\d+\.\d+$/', $_wp_wanted) && is_readable($_version_file)) {
	$_wp_installed = (static function ($file) {
		require $file;
		return $wp_version;
	})($_version_file);

	// WordPress calls x.y.0 plain x.y.
	if (preg_replace('/^(\d+\.\d+)\.0$/', '$1', $_wp_wanted) !== $_wp_installed) {
		echo "The test install is WordPress {$_wp_installed}, but docker-compose.yml pins {$_wp_wanted}." . PHP_EOL;
		echo 'Replace it with: docker compose build test && npm run test:php-setup' . PHP_EOL;
		exit(1);
	}
}

// Load PHPUnit autoloader first (required for WordPress test bootstrap to detect PHPUnit version)
if ( file_exists( dirname( __DIR__ ) . '/vendor/autoload.php' ) ) {
	require_once dirname( __DIR__ ) . '/vendor/autoload.php';
}

// Load Genesis, WooCommerce and Groups stubs before WordPress initialises so
// all genesis_* / WC functions and Groups_* classes exist when theme files are
// parsed and when hook callbacks fire during go_to().
require_once __DIR__ . '/stubs/GenesisStubs.php';
require_once __DIR__ . '/stubs/WooCommerceStubs.php';
require_once __DIR__ . '/stubs/GroupsStubs.php';

// Give access to tests_add_filter() function.
require_once "{$_tests_dir}/includes/functions.php";

/**
 * Registers theme.
 */
function _register_theme()
{

	$theme_dir     = dirname(__DIR__);
	$current_theme = basename($theme_dir);
	$theme_root    = dirname($theme_dir);

	// add_filter( 'template_directory', 'fix_phpunit_get_template_directory', 10, 3 );

	add_filter('theme_root', function () use ($theme_root) {
		return $theme_root;
	});

	register_theme_directory($theme_root);

	add_filter('pre_option_template', function () use ($current_theme) {
		return $current_theme;
	});

	add_filter('pre_option_stylesheet', function () use ($current_theme) {
		return $current_theme;
	});
}

function fix_phpunit_get_template_directory($template_dir, $template, $theme_root)
{
	return wp_get_theme()->parent()->get_stylesheet_directory();
}

tests_add_filter('muplugins_loaded', '_register_theme');

// Start up the WP testing environment.
require "{$_tests_dir}/includes/bootstrap.php";

// Load theme functions after WordPress is loaded
require_once dirname(dirname(__FILE__)) . '/functions.php';

// Load test data factories and fixtures
require_once __DIR__ . '/factories/TestDataFactory.php';
require_once __DIR__ . '/fixtures/TestFixtures.php';
require_once __DIR__ . '/seeders/TestDataSeeder.php';
require_once __DIR__ . '/seeders/TestSeederConfig.php';
require_once __DIR__ . '/seeders/EnhancedTestDataSeeder.php';
require_once __DIR__ . '/verification/DatabaseIsolationVerifier.php';
